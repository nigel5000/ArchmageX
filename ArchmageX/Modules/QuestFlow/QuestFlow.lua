local NAME, _AMX = ...; local Q = _AMX and _AMX.Module and _AMX.Module("QuestFlow") or _AMX
Q.name,Q.version,Q.title=NAME,"0.1.14","InstantQuestFlow"
local frame=CreateFrame("Frame")
local ready,session,pending=false,nil,nil
local closing,lastQuestAt=nil,0
local leftShiftHeld=false
local StartWatch,StopWatch

function Q.Secret(v) return issecretvalue and issecretvalue(v) or false end
function Q.Number(v)
    return not Q.Secret(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
function Q.Integer(v,low,high)
    return Q.Number(v) and v==math.floor(v) and v>=(low or 0) and v<=(high or 1000000000)
end
function Q.Text(v) return not Q.Secret(v) and type(v)=="string" and v~="" end
function Q.Table(v) return not Q.Secret(v) and type(v)=="table" end
function Q.Call(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and not Q.Secret(value) then return value end
end
function Q.True(v) return not Q.Secret(v) and (v==true or v==1) end
function Q.Say(message) DEFAULT_CHAT_FRAME:AddMessage("|cffc8e6b5"..Q.title..":|r "..message) end
local function SafeVal(v)
    if Q.Secret(v) then return "<secret>"
    elseif v==nil then return "nil"
    else return tostring(v) end
end
local MAX_DEBUG_ENTRIES=400
local debugLog,debugEvicted={},0
local function Debug(message)
    if ready and Q.db and Q.db.debug then
        local ts=type(time)=="function" and Q.Call(time) or 0
        local clock=type(date)=="function" and Q.Call(date,"%H:%M:%S") or "00:00:00"
        debugLog[#debugLog+1]={ts=Q.Number(ts) and ts or 0,clock=Q.Text(clock) and clock or "00:00:00",text=tostring(message or "")}
        if #debugLog>MAX_DEBUG_ENTRIES then
            table.remove(debugLog,1)
            debugEvicted=debugEvicted+1
        end
        if type(Q.RefreshDebugWindow)=="function" then pcall(Q.RefreshDebugWindow,true) end
    end
end
local function SyncDebugEvents()
    local on=ready and Q.db and Q.db.debug
    for _,ev in ipairs({"UI_ERROR_MESSAGE","CHAT_MSG_SYSTEM"}) do
        if on then
            pcall(frame.RegisterEvent,frame,ev)
        elseif type(frame.UnregisterEvent)=="function" then
            pcall(frame.UnregisterEvent,frame,ev)
        end
    end
end
function Q.GetDebugLog() return debugLog,debugEvicted end
function Q.ClearDebugLog()
    debugLog,debugEvicted={},0
    if type(Q.RefreshDebugWindow)=="function" then pcall(Q.RefreshDebugWindow,false) end
end
function Q.SetDebugEnabled(enabled)
    if not ready or not Q.db then return end
    Q.db.debug=enabled==true
    SyncDebugEvents()
    if type(Q.RefreshDebugWindow)=="function" then pcall(Q.RefreshDebugWindow,false) end
end
function Q.BuildDebugReport()
    local buildStr="Unknown"
    if type(GetBuildInfo)=="function" then
        local ok,v,b,_,iface=pcall(GetBuildInfo)
        if ok and Q.Text(v) then
            buildStr=v..(Q.Text(b) and (" ("..b..")") or "")..(Q.Number(iface) and (" ["..iface.."]") or "")
        end
    end
    local gen=type(date)=="function" and Q.Call(date,"!%Y-%m-%d %H:%M:%S UTC") or "Unknown"
    local lines={
        "ArchmageX InstantQuestFlow "..Q.version,
        "Generated "..(Q.Text(gen) and gen or "Unknown"),
        "Client "..buildStr.." | ArchmageX "..(ArchmageX and ArchmageX.version or "not loaded"),
        "Debug capture "..(Q.db and Q.db.debug and "on" or "off").." | Automation "..(Q.db and Q.db.enabled and "on" or "off")
            .." | AutoGossip "..(Q.db and Q.db.autoGossip and "on" or "off")
            .." | Delay "..tostring(Q.db and Q.db.interactionDelay or 0).."s",
        ("%d entries retained | %d older entries evicted"):format(#debugLog,debugEvicted),
        "",
    }
    if #debugLog==0 then
        lines[#lines+1]="No debug entries captured yet. Enable Logging below (or /qf debug on), interact with a quest giver, then click Refresh."
    else
        for _,entry in ipairs(debugLog) do
            lines[#lines+1]=("[%s] %s"):format(entry.clock or "00:00:00",entry.text or "")
        end
    end
    return table.concat(lines,"\n"),#debugLog
end

local function NPC() local v=Q.Call(UnitGUID,"npc");return Q.Text(v) and v or nil end
local function QuestID() local v=Q.Call(GetQuestID);return Q.Integer(v,1) and v or nil end
local function NewSession(npc)
    pending=nil;closing=nil
    if StopWatch then StopWatch() end
    session={npc=npc,attempted={},tries={},accepted={},turnedIn={},titles={},acceptedTitles={},turnedTitles={},rewardTitles={},trivial={}}
    return session
end
local function Context()
    local npc=NPC()
    if not session or (npc and session.npc and npc~=session.npc) then NewSession(npc) end
    if npc then session.npc=npc end
    return session
end
local function LeftShiftDown()
    return leftShiftHeld or Q.True(Q.Call(IsLeftShiftKeyDown))
end
local function Allowed()
    return ready and Q.db.enabled and session and not session.manual and not LeftShiftDown() and not Q.True(Q.Call(IsShiftKeyDown)) and
        (not session.npc or NPC()==session.npc)
end
local function Status(text) Q.status=text end
local function Now() local at=Q.Call(GetTime);return Q.Number(at) and at or 0 end
local function Shown(widget)
    return widget and not Q.Secret(widget) and Q.Call(widget.IsShown,widget)==true
end
local function HasChoiceHeader()
    return Shown(QuestInfoRewardsFrame and QuestInfoRewardsFrame.ItemChooseText) or Shown(QuestRewardItemChooseText)
end
local function VisiblePage()
    -- Read the native panels instead of assuming an earlier page event still
    -- describes the window. Some transitions arrive without another event.
    local panels={reward=QuestFrameRewardPanel,progress=QuestFrameProgressPanel,
        detail=QuestFrameDetailPanel,greeting=QuestFrameGreetingPanel}
    local known=next(panels)~=nil or GossipFrame~=nil
    if Shown(QuestFrame) then
        for _,page in ipairs({"reward","progress","detail","greeting"}) do
            if Shown(panels[page]) then return page,true end
        end
    end
    if Shown(GossipFrame) then return "gossip",true end
    return nil,known
end
local function ResponseWait()
    local latency=0
    if type(GetNetStats)=="function" then
        local ok,download,upload,home,world=pcall(GetNetStats)
        if ok then
            if Q.Number(home) and home>=0 then latency=math.max(latency,home) end
            if Q.Number(world) and world>=0 then latency=math.max(latency,world) end
        end
    end
    return math.min(5,math.max(1,latency*.004+.5))
end
local function Attempt(key,fn,...)
    if not Allowed() or session.attempted[key] or type(fn)~="function" then return false end
    local context=session
    context.attempted[key]=true
    context.tries[key]=(context.tries[key] or 0)+1
    context.flight={key=key,page=context.page,id=context.page=="confirm" and context.confirmID or QuestID(),at=Now(),wait=ResponseWait()}
    if key:sub(1,7)=="reward:" then
        local title=context.titles[context.flight.id]
        if title then context.rewardTitles[title]=true end
    end
    local ok,result=pcall(fn,...)
    if not ok or not Q.Secret(result) and result==false then
        context.flight=nil;context.manual=true
        if StopWatch then StopWatch() end
        Debug("ATTEMPT key="..SafeVal(key).." DECLINED result="..SafeVal(result))
        Status("The client declined this action. Use the normal quest buttons.")
        return false
    end
    return ok
end

local function Pick(key,fn,id,title)
    if session.attempted[key] or type(fn)~="function" then return false end
    session.selecting=true
    session.selectedTitle=title
    local ok=Attempt(key,fn,id)
    if not ok then session.selecting=nil end
    return ok
end

-- Menu rows carry the same trivial flag used by the native quest giver.
-- Keep readable flags by quest ID for the transition to the offer page.
local function MayAccept(id,flag)
    local hasID=Q.Integer(id,1)
    if not Q.Secret(flag) and (type(flag)=="boolean" or flag==0 or flag==1) then
        local trivial=Q.True(flag)
        if hasID then session.trivial[id]=trivial end
        return not Q.db.skipLowLevel or not trivial
    end
    if not Q.db.skipLowLevel then return true end
    if not hasID then return false end
    local trivial=session.trivial[id]
    if trivial==nil then trivial=Q.Call(C_QuestLog and C_QuestLog.IsQuestTrivial,id) end
    return trivial==false or trivial==0
end

local function GreetingOfferAllowed(index)
    if not Q.db.skipLowLevel then return true end
    local ok,flag,_,_,_,id=pcall(GetAvailableQuestInfo,index)
    return ok and MayAccept(id,flag)
end

local function IsDialogueGossipOption(opt)
    if not Q.Table(opt) then return false end
    if opt.status~=nil and not Q.Secret(opt.status) and opt.status~=0 then return false end
    local icon=(not Q.Secret(opt.overrideIconID) and opt.overrideIconID) or (not Q.Secret(opt.icon) and opt.icon) or nil
    if Q.Number(icon) then
        return icon==132053 or icon==1019848
    elseif Q.Text(icon) then
        return icon:lower():find("gossipgossipicon",1,true)~=nil
    end
    return Q.Text(opt.type) and opt.type:lower()=="gossip"
end

local function IsGossipOptionFlight(flight)
    return flight and flight.key and flight.key:sub(1,13)=="gossip-option"
end

local function Gossip()
    if session.selecting or session.choice then return end
    local gossip=C_GossipInfo
    if not gossip then return end
    local active=Q.Call(gossip.GetActiveQuests)
    if Q.Table(active) then
        for _,quest in ipairs(active) do
            if Q.Table(quest) and Q.Integer(quest.questID,1) and Q.True(quest.isComplete) and
                not session.turnedIn[quest.questID] and
                Pick("gossip-active:"..quest.questID,gossip.SelectActiveQuest,quest.questID) then
                Debug("STEP gossip -> SelectActiveQuest("..quest.questID..")")
                return
            end
        end
    end
    local available=Q.Call(gossip.GetAvailableQuests)
    if Q.Table(available) then
        for _,quest in ipairs(available) do
            if Q.Table(quest) and Q.Integer(quest.questID,1) and not session.accepted[quest.questID] and
                not session.turnedIn[quest.questID] and not session.tries["reward:"..quest.questID] and MayAccept(quest.questID,quest.isTrivial) and
                Pick("gossip-available:"..quest.questID,gossip.SelectAvailableQuest,quest.questID) then
                Debug("STEP gossip -> SelectAvailableQuest("..quest.questID..")")
                return
            end
        end
    end
    if Q.db.autoGossip and (not Q.Table(available) or #available==0) and (session.gossipSteps or 0)<16 then
        local options=Q.Call(gossip.GetOptions)
        if Q.Table(options) and #options==1 and IsDialogueGossipOption(options[1]) then
            local opt=options[1]
            local optID=Q.Integer(opt.gossipOptionID,1) and opt.gossipOptionID or nil
            local orderIdx=Q.Integer(opt.orderIndex,0) and opt.orderIndex or nil
            local optName=Q.Text(opt.name) and opt.name or ""
            if optID and type(gossip.SelectOption)=="function" then
                local key="gossip-option:"..optID..":"..optName
                if Pick(key,gossip.SelectOption,optID,optName) then
                    session.gossipSteps=(session.gossipSteps or 0)+1
                    Debug("STEP gossip -> SelectOption("..optID..") name="..optName)
                    Status("Advancing conversation.")
                    return
                end
            elseif orderIdx and type(gossip.SelectOptionByIndex)=="function" then
                local body=gossip.GetText and Q.Call(gossip.GetText) or nil
                local snippet=Q.Text(body) and body:sub(1,64) or ""
                local key="gossip-option-idx:"..orderIdx..":"..optName..":"..snippet
                if Pick(key,gossip.SelectOptionByIndex,orderIdx,optName) then
                    session.gossipSteps=(session.gossipSteps or 0)+1
                    Debug("STEP gossip -> SelectOptionByIndex("..orderIdx..") name="..optName)
                    Status("Advancing conversation.")
                    return
                end
            end
        end
    end
    Status("Ready for the next quest giver.")
end

local function Greeting()
    if session.selecting or session.choice then return end
    local active=Q.Call(GetNumActiveQuests)
    if Q.Integer(active,0,1000) and type(GetActiveTitle)=="function" then
        for index=1,active do
            local ok,title,complete=pcall(GetActiveTitle,index)
            if ok and Q.Text(title) and Q.True(complete) and not session.turnedTitles[title] and
                Pick("greeting-active:"..title,SelectActiveQuest,index,title) then
                Debug("STEP greeting -> SelectActiveQuest("..index..") title="..title)
                return
            end
        end
    end
    local available=Q.Call(GetNumAvailableQuests)
    if Q.Integer(available,0,1000) then
        for index=1,available do
            local title=Q.Call(GetAvailableTitle,index)
            if Q.Text(title) and not session.acceptedTitles[title] and not session.turnedTitles[title] and
                not session.rewardTitles[title] and GreetingOfferAllowed(index) and
                Pick("greeting-available:"..title,SelectAvailableQuest,index,title) then
                Debug("STEP greeting -> SelectAvailableQuest("..index..") title="..title)
                return
            end
        end
    end
    Status("Ready for the next quest giver.")
end

local function Step()
    if not Allowed() then return end
    if session.choice then Status("Choose a reward and complete that quest manually.");return end
    if session.flight then return end
    local page=session.page
    local visible,known=VisiblePage()
    if page~="confirm" and known and visible~=page then
        Debug("STEP skip: page="..SafeVal(page).." vis="..SafeVal(visible))
        return
    end
    if page=="gossip" then Gossip();return end
    if page=="greeting" then Greeting();return end
    if page=="confirm" then
        local id=session.confirmID
        -- A player can dismiss the shared quest while the override is held.
        if session.checkConfirm and not Q.Call(StaticPopup_FindVisible or StaticPopup_Visible,"QUEST_ACCEPT") then return end
        if id and MayAccept(id) and Attempt("confirm:"..id,ConfirmAcceptQuest) then
            Debug("STEP confirm q="..id.." -> ConfirmAcceptQuest()")
            Q.Call(StaticPopup_Hide,"QUEST_ACCEPT")
        end
        return
    end
    if QuestFrame and Q.Call(QuestFrame.IsShown,QuestFrame)~=true then return end
    local id=QuestID()
    if not id then return end
    if session.turnedIn[id] then return end
    if page=="detail" then
        if session.accepted[id] then return end
        if not MayAccept(id) then
            Debug("STEP detail q="..id.." -> WAIT (low-level/unreadable)")
            Status("Quest left open for manual acceptance.");return
        end
        local automatic=Q.True(Q.Call(QuestGetAutoAccept))
        local key=(automatic and "ack:" or "accept:")..id
        if session.attempted[key] then return end
        Debug("STEP detail q="..id.." auto="..tostring(automatic).." -> "..(automatic and "AcknowledgeAutoAcceptQuest()" or "AcceptQuest()"))
        Status("Accepting quest.")
        Attempt(key,automatic and AcknowledgeAutoAcceptQuest or AcceptQuest)
    elseif page=="progress" then
        if session.attempted["complete:"..id] then return end
        if Q.True(Q.Call(IsQuestCompletable)) then
            Debug("STEP progress q="..id.." completable=true -> CompleteQuest()")
            Status("Opening quest rewards.");Attempt("complete:"..id,CompleteQuest)
        else
            Debug("STEP progress q="..id.." -> WAIT (not completable)")
            Status("This quest is not ready to turn in.")
        end
    elseif page=="reward" then
        if session.attempted["reward:"..id] then return end
        if QuestFrameCompleteQuestButton and Q.Call(QuestFrameCompleteQuestButton.IsEnabled,QuestFrameCompleteQuestButton)==false then
            Debug("STEP reward q="..id.." -> WAIT (CompleteQuestButton disabled)")
            return
        end
        local choices=Q.Call(GetNumQuestChoices)
        if not Q.Integer(choices,0,1000) then
            Debug("STEP reward q="..id.." -> WAIT (unreadable choices="..SafeVal(choices)..")")
            Status("Waiting for reward information.");return
        end
        local cost=type(GetQuestMoneyToGet)=="function" and Q.Call(GetQuestMoneyToGet) or 0
        if Q.Number(cost) and cost>0 then
            session.choice=id;StopWatch()
            Debug("STEP reward q="..id.." cost="..cost.." -> WAIT (coin turn-in)")
            Status("Confirm coin turn-in manually.");return
        end
        local chooseHdr=HasChoiceHeader()
        local rewards=Q.Call(GetNumQuestRewards)
        if choices>1 or chooseHdr then
            session.choice=id;StopWatch()
            Debug("STEP reward q="..id.." ch="..choices.." rew="..SafeVal(rewards).." chooseHdr="..tostring(chooseHdr).." -> WAIT (selectable rewards)")
            Status("Choose a reward and complete that quest manually.")
        else
            local arg=choices==1 and 1 or 0
            Debug("STEP reward q="..id.." ch="..choices.." rew="..SafeVal(rewards).." cost="..SafeVal(cost).." -> GetQuestReward("..arg..")")
            Status("Turning in quest.");Attempt("reward:"..id,GetQuestReward,arg)
        end
    end
end

StopWatch=function() frame:SetScript("OnUpdate",nil) end
StartWatch=function()
    if not Allowed() or session.choice then StopWatch();return end
    local context=session
    context.watchUntil=Now()+18
    local elapsed=0
    frame:SetScript("OnUpdate",function(_,delta)
        elapsed=elapsed+delta;if elapsed<.1 then return end;elapsed=0
        if session~=context or not Allowed() or context.choice then StopWatch();return end
        local now=Now()
        if now>=context.watchUntil then StopWatch();return end
        local visible,known=VisiblePage()
        local page=visible
        -- Leave a frame transition alone briefly before recovering a missed
        -- event from the actual visible panel.
        if context.page~="confirm" and page and page~=context.page and now-(context.pageAt or 0)>=.15 then
            Debug("WATCH recovered page="..page.." (was "..SafeVal(context.page)..")")
            context.page=page;context.pageAt=now
            if page=="gossip" or page=="greeting" then context.menu=page end
            context.flight=nil;context.selecting=nil
            local id,title=QuestID(),Q.Call(GetTitleText) or context.selectedTitle
            if id and Q.Text(title) then context.titles[id]=title end
        end
        if context.page~="confirm" and known and not visible then return end
        local action=context.flight
        if action then
            -- An acceptance can be proven even if its acknowledgement event
            -- was missed. Historical completion flags do not prove turn-ins.
            if (action.key:sub(1,7)=="accept:" or action.page=="confirm") and action.id and
                Q.True(Q.Call(C_QuestLog and C_QuestLog.IsOnQuest,action.id)) then
                context.accepted[action.id]=true
                local title=context.titles[action.id]
                if title then context.acceptedTitles[title]=true end
                context.flight=nil;context.selecting=nil
                if action.page=="confirm" then context.page=visible or context.menu end
            elseif now-action.at>=action.wait then
                if context.tries[action.key]>=3 then
                    context.manual=true;StopWatch()
                    Debug("WATCH timeout -> manual key="..SafeVal(action.key))
                    Status("The client did not advance. Use the normal quest buttons or reopen this NPC.");return
                end
                -- Retry only the currently visible page for the same NPC.
                -- The next Step rereads quest lists, IDs and reward choices.
                Debug("WATCH retry key="..SafeVal(action.key).." try="..SafeVal(context.tries[action.key]))
                context.attempted[action.key]=nil
                context.flight=nil;context.selecting=nil
            else return end
        end
        Q.Queue()
    end)
end

function Q.Queue()
    if not Allowed() or pending then return end
    local ticket,context={},session
    pending=ticket
    local function Run()
        if pending~=ticket then return end
        pending=nil
        if session==context then Step() end
    end
    -- Zero still defers to another frame. Recovery waits for a response before
    -- allowing a bounded retry; ordinary page events advance immediately.
    if C_Timer and type(C_Timer.After)=="function" then C_Timer.After(Q.db.interactionDelay,Run) else Run() end
end

function Q.SetInteractionDelay(value)
    if not ready then return false end
    if not Q.Number(value) or value<0 or value>2 then
        Q.Say("Interaction delay must be a number from 0 to 2 seconds. 0 is fastest.")
        return false
    end
    Q.db.interactionDelay=value
    -- Invalidate an old timer before scheduling the current page at the new
    -- speed. Its callback may still fire, but cannot perform a second action.
    pending=nil
    if StartWatch then StartWatch() end
    Q.Say("Interaction delay = "..value.." seconds. 0 is fastest.")
    Q.Queue()
    return true
end

function Q.SetEnabled(enabled)
    Q.db.enabled=not not enabled;pending=nil
    if not Q.db.enabled then closing=nil end
    if Q.db.enabled then StartWatch() else StopWatch() end
    Status(Q.db.enabled and "Ready for the next quest giver." or "Automation is off.")
    if Q.RefreshMinimap then Q.RefreshMinimap() end
    Q.Say(Q.db.enabled and "ON. Reward choices stay manual." or "OFF.")
    if Q.db.enabled then Q.Queue() end
end

SLASH_QUESTFLOW1="/qf"
SLASH_QUESTFLOW2="/questflow"
SLASH_QUESTFLOW3="/instantquestflow"
SlashCmdList.QUESTFLOW=function(message)
    if not ready then return end
    local command,argument=(message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if command=="minimap" and ArchmageX and ArchmageX:IsManaging("QuestFlow") then ArchmageX:Command("minimap "..argument);return end
    if command=="" or command=="toggle" then Q.SetEnabled(not Q.db.enabled)
    elseif command=="on" then Q.SetEnabled(true)
    elseif command=="off" then Q.SetEnabled(false)
    elseif command=="skiplow" then
        if argument=="on" or argument=="off" then
            Q.db.skipLowLevel=argument=="on"
            if session and session.page then StartWatch();Q.Queue() end
        elseif argument~="" then Q.Say("Use /qf skiplow on or /qf skiplow off.");return end
        Q.Say("Skip low-level quests: "..(Q.db.skipLowLevel and "on." or "off."))
    elseif command=="gossip" then
        if argument=="on" or argument=="off" then
            Q.db.autoGossip=argument=="on"
            if session and session.page=="gossip" then StartWatch();Q.Queue() end
        elseif argument~="" then Q.Say("Use /qf gossip on or /qf gossip off.");return end
        Q.Say("Advance single-option conversations: "..(Q.db.autoGossip and "on." or "off."))
    elseif command=="debug" then
        if argument=="" or argument=="open" or argument=="show" or argument=="window" then
            if type(Q.OpenDebugWindow)=="function" then
                Q.OpenDebugWindow()
            else
                Q.Say("Debug logging: "..(Q.db.debug and "on." or "off.").." Use /qf debug on, /qf debug off, or /qf debug clear.")
            end
            return
        elseif argument=="on" or argument=="off" then
            Q.SetDebugEnabled(argument=="on")
            Q.Say("Debug logging: "..(Q.db.debug and "on. Use /qf debug to open the Debug Log window." or "off."))
        elseif argument=="clear" then
            Q.ClearDebugLog()
            Q.Say("Debug log cleared.")
        else
            Q.Say("Use /qf debug [on|off|clear] (or /qf debug to open the Debug Log window).");return
        end
    elseif command=="delay" then
        if argument=="" then Q.Say("Interaction delay = "..Q.db.interactionDelay.." seconds. /qf delay 0 is fastest.")
        else Q.SetInteractionDelay(tonumber(argument)) end
    elseif command=="status" then
        local status=Q.db.enabled and session and session.page and LeftShiftDown() and "Paused while Left Shift is held." or Q.status
        Q.Say((Q.db.enabled and "ON. " or "OFF. ")..status.." Interaction delay: "..Q.db.interactionDelay.."s. Debug: "..(Q.db.debug and "on." or "off."))
    elseif command=="minimap" then
        if argument=="show" then Q.db.showMinimapButton=true
        elseif argument=="hide" then Q.db.showMinimapButton=false
        elseif argument=="" or argument=="toggle" then Q.db.showMinimapButton=not Q.db.showMinimapButton
        else Q.Say("/qf minimap [show|hide]: show or hide the minimap button.");return end
        if Q.RefreshMinimap then Q.RefreshMinimap() end
    else Q.Say("/qf [on|off|status] | /qf skiplow [on|off] | /qf gossip [on|off] | /qf debug [on|off|clear] | /qf delay [0-2 seconds] | /qf minimap [show|hide]. Hold Left Shift to pause. Release to resume.") end
end

local pages={GOSSIP_SHOW="gossip",QUEST_GREETING="greeting",QUEST_DETAIL="detail",QUEST_PROGRESS="progress",QUEST_COMPLETE="reward"}
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent",function(self,event,arg1,arg2,arg3)
    if event=="ADDON_LOADED" then
        if arg1==NAME and not ready then
            if not Q.Table(QuestFlowDB) then QuestFlowDB={} end
            Q.db=QuestFlowDB
            if Q.Secret(Q.db.enabled) or type(Q.db.enabled)~="boolean" then Q.db.enabled=true end
            if Q.Secret(Q.db.skipLowLevel) or type(Q.db.skipLowLevel)~="boolean" then Q.db.skipLowLevel=true end
            if Q.Secret(Q.db.autoGossip) or type(Q.db.autoGossip)~="boolean" then Q.db.autoGossip=false end
            if Q.Secret(Q.db.debug) or type(Q.db.debug)~="boolean" then Q.db.debug=false end
            if not Q.Number(Q.db.interactionDelay) or Q.db.interactionDelay<0 or Q.db.interactionDelay>2 then Q.db.interactionDelay=0 end
            if Q.Secret(Q.db.showMinimapButton) or type(Q.db.showMinimapButton)~="boolean" then Q.db.showMinimapButton=true end
            if not Q.Number(Q.db.minimapAngle) then Q.db.minimapAngle=220 end
            Q.db.minimapAngle=Q.db.minimapAngle%360
            ready=true;Status(Q.db.enabled and "Ready for the next quest giver." or "Automation is off.")
            for _,name in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","GOSSIP_SHOW","GOSSIP_CLOSED","QUEST_GREETING",
                "QUEST_DETAIL","QUEST_PROGRESS","QUEST_COMPLETE","QUEST_FINISHED","QUEST_ACCEPT_CONFIRM",
                "QUEST_ACCEPTED","QUEST_TURNED_IN","QUEST_ITEM_UPDATE","MINIMAP_UPDATE_ZOOM","MODIFIER_STATE_CHANGED"}) do self:RegisterEvent(name) end
            for _,name in ipairs({"GOSSIP_OPTIONS_REFRESHED","QUEST_LOG_UPDATE"}) do pcall(self.RegisterEvent,self,name) end
            SyncDebugEvents()
        end
        if ready and Q.RefreshMinimap then Q.RefreshMinimap() end
        return
    end
    if not ready then return end
    if event=="MODIFIER_STATE_CHANGED" then
        if not Q.Text(arg1) or arg1~="LSHIFT" or Q.Secret(arg2) then return end
        leftShiftHeld=Q.True(arg2) or arg2=="1"
        if not session or not session.page then return end
        if leftShiftHeld then
            pending=nil;StopWatch()
            if session.page=="confirm" then session.checkConfirm=true end
        elseif Allowed() and not session.choice then
            StartWatch();Q.Queue()
        end
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="MINIMAP_UPDATE_ZOOM" then
        if Q.RefreshMinimap then Q.RefreshMinimap() end
    elseif event=="GOSSIP_CLOSED" then
        lastQuestAt=Now()
        if not Q.True(arg1) then
            local visible=VisiblePage()
            if visible and visible~="gossip" then
                Debug("EVT GOSSIP_CLOSED arg1=false vis="..visible.." -> kept session")
            else
                local stashed=false
                if session and session.page=="gossip" then
                    closing={session=session,at=lastQuestAt,npc=session.npc}
                    stashed=true
                end
                session,pending=nil,nil;StopWatch()
                Debug("EVT GOSSIP_CLOSED arg1=false vis="..SafeVal(visible).." stashed="..tostring(stashed))
            end
        else
            Debug("EVT GOSSIP_CLOSED arg1=true")
        end
    elseif pages[event] then
        lastQuestAt=Now()
        if not session and closing and event~="GOSSIP_SHOW" and closing.npc and closing.npc==NPC() and (lastQuestAt-closing.at)<=.2 then
            session=closing.session;closing=nil
            Debug("Restored session across GOSSIP_CLOSED -> "..event)
        else
            closing=nil
        end
        local s=Context();local previous=s.page;s.page=pages[event];s.pageAt=lastQuestAt
        if s.flight and (previous~=s.page or IsGossipOptionFlight(s.flight) or s.page~="gossip" and s.page~="greeting" and s.flight.id~=QuestID()) then
            if IsGossipOptionFlight(s.flight) then s.selecting=nil end
            s.flight=nil;pending=nil
        end
        if s.page=="gossip" or s.page=="greeting" then s.menu=s.page
        else
            s.selecting=nil
            local id,title=QuestID(),Q.Call(GetTitleText) or s.selectedTitle
            if id and Q.Text(title) then s.titles[id]=title end
        end
        if Q.True(Q.Call(IsRightShiftKeyDown)) then s.manual=true end
        if Q.db.debug then
            local vis=VisiblePage()
            if s.page=="gossip" then
                local g=C_GossipInfo
                local act=g and Q.Call(g.GetActiveQuests)
                local av=g and Q.Call(g.GetAvailableQuests)
                local op=g and Q.Call(g.GetOptions)
                Debug("EVT GOSSIP_SHOW vis="..SafeVal(vis).." active="..(Q.Table(act) and #act or 0).." avail="..(Q.Table(av) and #av or 0).." opts="..(Q.Table(op) and #op or 0).." autoGossip="..tostring(Q.db.autoGossip).." manual="..tostring(s.manual==true))
            elseif s.page=="reward" then
                local qid=QuestID()
                Debug("EVT QUEST_COMPLETE vis="..SafeVal(vis).." q="..SafeVal(qid).." ch="..SafeVal(Q.Call(GetNumQuestChoices)).." rew="..SafeVal(Q.Call(GetNumQuestRewards)).." cost="..SafeVal(type(GetQuestMoneyToGet)=="function" and Q.Call(GetQuestMoneyToGet) or 0).." chooseHdr="..tostring(HasChoiceHeader()).." manual="..tostring(s.manual==true))
            elseif s.page=="progress" then
                Debug("EVT QUEST_PROGRESS vis="..SafeVal(vis).." q="..SafeVal(QuestID()).." completable="..SafeVal(Q.Call(IsQuestCompletable)).." manual="..tostring(s.manual==true))
            else
                Debug("EVT "..event.." page="..s.page.." vis="..SafeVal(vis).." q="..SafeVal(QuestID()).." manual="..tostring(s.manual==true))
            end
        end
        if not s.manual then StartWatch();Q.Queue() end
    elseif event=="QUEST_ACCEPT_CONFIRM" then
        closing=nil;lastQuestAt=Now()
        local s=Context();s.page="confirm";s.pageAt=lastQuestAt;s.flight=nil;s.confirmID=Q.Integer(arg3,1) and arg3 or QuestID()
        s.checkConfirm=LeftShiftDown()
        if Q.True(Q.Call(IsRightShiftKeyDown)) then s.manual=true end
        Debug("EVT QUEST_ACCEPT_CONFIRM q="..SafeVal(s.confirmID).." manual="..tostring(s.manual==true))
        if not s.manual then StartWatch();Q.Queue() end
    elseif event=="QUEST_ACCEPTED" or event=="QUEST_TURNED_IN" then
        lastQuestAt=Now()
        if not session then return end
        local id=event=="QUEST_ACCEPTED" and Q.Integer(arg2,1) and arg2 or arg1
        Debug("EVT "..event.." q="..SafeVal(id))
        if Q.Integer(id,1) then
            local title=session.titles[id]
            if event=="QUEST_ACCEPTED" then
                session.accepted[id]=true;if title then session.acceptedTitles[title]=true end
            else
                session.turnedIn[id]=true;if title then session.turnedTitles[title]=true end
                if session.choice==id then session.choice=nil end
            end
        end
        if session.flight and session.flight.id and session.flight.id~=id and
            session.flight.page~="gossip" and session.flight.page~="greeting" then return end
        session.flight=nil
        session.selecting=nil;session.page=session.menu
        if not session.manual then StartWatch();Q.Queue() end
    elseif event=="QUEST_FINISHED" then
        lastQuestAt=Now()
        local visible=VisiblePage()
        Debug("EVT QUEST_FINISHED vis="..SafeVal(visible).." page="..SafeVal(session and session.page))
        if session and (visible=="gossip" or visible=="greeting" or session.page=="gossip" or session.page=="greeting") then
            -- A trailing close for the previous quest must not cancel a newly
            -- opened menu or its queued next selection.
            if visible then session.page=visible;session.menu=visible end
            if not session.manual then StartWatch();Q.Queue() end
        else
            if session then session.page=nil;session.selecting=nil;session.choice=nil;session.flight=nil end
            pending=nil;StopWatch()
        end
    elseif (event=="GOSSIP_OPTIONS_REFRESHED" or event=="QUEST_LOG_UPDATE") and session and not session.manual then
        local page=VisiblePage()
        if page=="gossip" or page=="greeting" then
            lastQuestAt=Now()
            if event=="GOSSIP_OPTIONS_REFRESHED" then
                Debug("EVT GOSSIP_OPTIONS_REFRESHED page="..page)
                if IsGossipOptionFlight(session.flight) then
                    session.flight=nil;session.selecting=nil;pending=nil
                end
            end
            session.page=page;session.menu=page;session.pageAt=lastQuestAt;StartWatch();Q.Queue()
        end
    elseif event=="QUEST_ITEM_UPDATE" and session and session.page=="reward" and not session.manual then
        lastQuestAt=Now()
        Debug("EVT QUEST_ITEM_UPDATE q="..SafeVal(QuestID()).." ch="..SafeVal(Q.Call(GetNumQuestChoices)).." rew="..SafeVal(Q.Call(GetNumQuestRewards)).." chooseHdr="..tostring(HasChoiceHeader()))
        Q.Queue()
    elseif event=="UI_ERROR_MESSAGE" then
        if Q.db.debug and (Now()-lastQuestAt)<=4 then
            Debug("UI_ERROR code="..SafeVal(arg1).." msg="..SafeVal(arg2).." page="..SafeVal(session and session.page).." vis="..SafeVal(VisiblePage()).." q="..SafeVal(QuestID()))
        end
    elseif event=="CHAT_MSG_SYSTEM" then
        if Q.db.debug and (Now()-lastQuestAt)<=4 and Q.Text(arg1) then
            local low=arg1:lower()
            if low:find("fail",1,true) or low:find("reward",1,true) or low:find("choose",1,true) or
                low:find("inventory",1,true) or low:find("quest",1,true) or low:find("completed",1,true) or low:find("accepted",1,true) then
                Debug("SYS: "..arg1)
            end
        end
    end
end)
