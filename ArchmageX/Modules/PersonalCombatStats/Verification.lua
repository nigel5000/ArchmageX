local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local current,known,windows,groups,byID,seed,opening,early
local kinds,enabled,nextPoll,lastEnded,baselineAt,latestID,serial
local keys={"damageDone","damageTaken","healthRestored"}
local keySet={damageDone=true,damageTaken=true,healthRestored=true}
local maxWindows=256
local coverage={events=0,corrections=0,abandoned=0}
local readCursor=0
PCS.verificationCoverage=coverage

local function Table(value) return PCS.Public(value) and type(value)=="table" end
local function ID(value) return PCS.Number(value) and value>0 and value==math.floor(value) end
local function IDs()
    local sessions=PCS.Read(C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions)
    if not Table(sessions) or #sessions>512 then return end
    local result={}
    for _,session in ipairs(sessions) do
        if not Table(session) or not ID(session.sessionID) then return end
        result[session.sessionID]=true
    end
    return result
end

function PCS.NativeRestrictionReason()
    local combat=PCS.Read(UnitAffectingCombat,"player")
    if combat~=false then return "Waiting for the player to leave combat." end
    if type(InCombatLockdown)=="function" then
        local ok,value=pcall(InCombatLockdown)
        if not ok or not PCS.Public(value) then return "Waiting for a readable combat-lockdown state." end
        if value then return "Waiting for combat lockdown to end." end
    end
    local api=C_RestrictedActions and C_RestrictedActions.GetAddOnRestrictionState
    local types=Enum and Enum.AddOnRestrictionType
    if type(api)=="function" and Table(types) then
        -- Check current state on a later poll. IsAddOnRestrictionActive is
        -- deliberately false during the restriction-change event itself.
        -- Other restriction types may cover an entire map/run while a
        -- particular personal total is still public. Its own field guards
        -- decide availability; do not unnecessarily pause a whole dungeon.
        for _,name in ipairs({"Combat"}) do
            local kind=types[name]
            if PCS.Number(kind) then
                local value=PCS.Read(api,kind)
                if not PCS.Number(value) or value<0 then return "Waiting for readable server restriction state." end
                if value>0 then return "Waiting for server restrictions to clear ("..name..")." end
            end
        end
    end
end

local function Prepare(group)
    if group.live and not group.prepareDirty then return end
    group.live=group.live or {}
    for _,key in ipairs(keys) do group.live[key]=0 end
    group.active=false
    local first,last
    for _,window in ipairs(group.windows) do
        if not first or window.started<first.started then first=window end
        if not last or (window.ended or math.huge)>(last.ended or math.huge) then last=window end
        if not window.ended then group.active=true end
        for _,key in ipairs(keys) do group.live[key]=group.live[key]+window.live[key] end
    end
    if first then
        group.started,group.ended=first.started,last.ended
        group.historyStart,group.historyEnd=first.historyStart,last.historyEnd
        group.syncRun,group.syncScope,group.syncGeneration=first.syncRun,first.syncScope,first.syncGeneration
        group.catalogPetGUID=first.catalogPetGUID
    end
    group.prepareDirty=nil
end

local function Invalidate(group)
    group.probes,group.verified={},{}
    group.nextRead=0;group.prepareDirty=true
    group.nextRead=0
end

local function Merge(left,right)
    if left==right then return left end
    for _,window in ipairs(right.windows) do
        left.windows[#left.windows+1]=window;window.group=left
    end
    for id in pairs(right.nativeIDs) do left.nativeIDs[id]=true;byID[id]=left end
    for id in pairs(right.seenIDs) do left.seenIDs[id]=true end
    for id,state in pairs(right.catalogSessions) do left.catalogSessions[id]=state end
    for _,key in ipairs(keys) do left.applied[key]=(left.applied[key] or 0)+(right.applied[key] or 0) end
    for i=#groups,1,-1 do if groups[i]==right then table.remove(groups,i);break end end
    Invalidate(left);Prepare(left)
    return left
end

local function Attach(window,id)
    if seed[id] or window.closed then return end
    local group=byID[id]
    if window.group and group and window.group~=group then group=Merge(window.group,group)
    else group=group or window.group end
    if not group then
        serial=serial+1
        group={serial=serial,windows={},nativeIDs={},seenIDs={},applied={},probes={},verified={},catalogSessions={}}
        groups[#groups+1]=group
    end
    if not window.group then group.windows[#group.windows+1]=window;window.group=group end
    if not group.nativeIDs[id] then
        group.nativeIDs[id]=true;byID[id]=group
        group.id=group.id and math.min(group.id,id) or id
    end
    Invalidate(group);Prepare(group)
    PCS.Trace("NATIVE_LINK",id,group.serial,#group.windows)
    return group
end

local function Candidate(window,id)
    return not window.closed and not window.group and window.ids and not window.ids[id] and not seed[id]
end

local function Match(ids)
    -- Public session events are preferred. On clients without those events,
    -- retain the conservative one-to-one new-ID fallback. A late result
    -- that could belong to two captures must never be assigned by guesswork.
    for _,window in ipairs(windows) do
        if not window.group and not window.closed and window.ids then
            local found,count=nil,0
            for id in pairs(ids) do
                if not byID[id] and Candidate(window,id) then found,count=id,count+1 end
            end
            if count==1 then
                local owners=0
                for _,other in ipairs(windows) do if Candidate(other,found) then owners=owners+1 end end
                if owners==1 then Attach(window,found) end
            end
        end
    end
end

local function SessionEvent(id)
    if not ID(id) then return end
    coverage.events=coverage.events+1
    local newest=latestID
    latestID=math.max(latestID or 0,id)
    if seed[id] then return end
    local group=byID[id]
    if group then Invalidate(group) end
    -- Older session revisions must not absorb a newer active fight.
    if current and (not newest or id>=newest) then
        local ambiguous=false
        for _,window in ipairs(windows) do
            if window~=current and Candidate(window,id) then ambiguous=true;break end
        end
        if not ambiguous then
            local linked=Attach(current,id)
            if linked then linked.eventLinked=true end
            return
        end
    end
    if not group then
        local owner,count=nil,0
        for _,window in ipairs(windows) do
            if window.ended and Candidate(window,id) then owner,count=window,count+1 end
        end
        if count==1 then
            local linked=Attach(owner,id)
            if linked then linked.eventLinked=true end
        elseif count==0 then early[id]={at=GetTime()} end
    end
    nextPoll=0
end

local function WindowSpanMatches(span,window,allowActive)
    local ended=window.ended or allowActive and GetTime()
    return Table(span) and span.run==window.syncRun and span.generation==window.syncGeneration and
        (span.scope==window.syncScope or span.scope==window.syncScope-1 or span.scope==window.syncEndScope) and
        PCS.Number(span.first) and PCS.Number(span.last) and span.first>=window.started-0.5 and
        ended and span.last<=ended+0.5 and
        (not window.syncAfter or span.first>window.syncAfter)
end

function PCS.VerificationSpanMatches(span,fight)
    if fight.windows then
        for _,window in ipairs(fight.windows) do if WindowSpanMatches(span,window) then return true end end
        return false
    end
    return WindowSpanMatches(span,fight)
end

local function ObserveWindow(at)
    if current and at>=current.started then return current end
    for i=#windows,1,-1 do
        local window=windows[i]
        if not window.closed and at>=window.started-0.5 and window.ended and at<=window.ended+0.5 and
            (not window.syncAfter or at>window.syncAfter) then return window end
    end
end

function PCS.NoteVerificationObservation(key,at)
    if not enabled or not keySet[key] then return end
    at=at or GetTime()
    if not PCS.Number(at) then return end
    local window=ObserveWindow(at)
    if window and window.ended then
        -- Trailing feedback can arrive just after PLAYER_REGEN_ENABLED.
        -- Keep its original reset/level ownership instead of losing the tail.
        window.historyEnd=PCS.HistoryContext(at) or window.historyEnd
        if window.group then Invalidate(window.group);Prepare(window.group) end
    end
end

function PCS.RecordVerifiable(kind,amount,at)
    if not enabled or not kinds[kind] or not PCS.Number(amount) or amount<=0 then return end
    at=at or GetTime()
    local window=ObserveWindow(at)
    if window then
        window.live[kind]=window.live[kind]+amount
        if window.ended then window.historyEnd=PCS.HistoryContext(at) or window.historyEnd end
        if window.group then Invalidate(window.group) end
    elseif at>=(baselineAt or 0) and (not lastEnded or at>lastEnded+0.5) and GetTime()-at<=0.5 then
        if #opening>=256 then table.remove(opening,1) end
        opening[#opening+1]={kind=kind,amount=amount,at=at}
    end
end

function PCS.VerificationPending(key,scope)
    if not enabled or not kinds[key] or not PCS.history then return false end
    local record=scope or PCS.db
    local item=record.rowSync and record.rowSync.rows and record.rowSync.rows[key]
    if item and item.hard then return false end
    if item and item.spans and #item.spans>0 then
        for _,span in ipairs(item.spans) do
            local matched=false
            for _,window in ipairs(windows) do
                if not window.closed and (not window.group or not window.group.verified[key]) and WindowSpanMatches(span,window,true) then matched=true;break end
            end
            if not matched then return false end
        end
        return true
    end
    local wantedSession=scope and scope.id or PCS.history.liveID
    for _,window in ipairs(windows) do
        local group=window.group
        if not window.closed and (not group or not group.verified[key]) then
            local first,last=window.historyStart,window.historyEnd or PCS.HistoryContext()
            if first and last then
                if scope==PCS.history.cumulative then return true end
                if scope and scope.level and scope.level>=first.level and scope.level<=last.level then return true end
                if not scope or scope.id then
                    if wantedSession>=first.session and wantedSession<=last.session then return true end
                end
            end
        end
    end
    return false
end

function PCS.VerificationSummary()
    local waiting,unmatched=0,0
    for _,window in ipairs(windows or {}) do
        if not window.closed then
            if not window.group then unmatched=unmatched+1
            elseif not window.group.verified.damageDone then waiting=waiting+1 end
        end
    end
    return string.format("nativeGroups=%d waitingCaptures=%d unmatched=%d sessionEvents=%d corrections=%d abandoned=%d",
        #(groups or {}),waiting,unmatched,coverage.events,coverage.corrections,coverage.abandoned)
end

local function PlayerAmount(id,kind)
    local session=PCS.Read(C_DamageMeter.GetCombatSessionFromID,id,kind)
    if type(session)~="table" or not PCS.Public(session.combatSources) or type(session.combatSources)~="table" or
        #session.combatSources>512 then return end
    local amount,unknown
    local guid=PCS.Read(UnitGUID,"player")
    for _, actor in ipairs(session.combatSources) do
        if not PCS.Public(actor) or type(actor)~="table" then return end
        local own=PCS.Public(actor.isLocalPlayer) and actor.isLocalPlayer==true
        if not own and PCS.Public(actor.isLocalPlayer) and actor.isLocalPlayer==false then
            -- Public local-player flags are enough; other actors' names and
            -- GUIDs may be hidden and are never inspected here.
        elseif not own then
            if PCS.Public(actor.sourceGUID) and type(actor.sourceGUID)=="string" and type(guid)=="string" then own=actor.sourceGUID==guid
            else unknown=true end
        end
        if own then
            if amount~=nil or not PCS.Number(actor.totalAmount) or actor.totalAmount<0 then return end
            amount=actor.totalAmount
        end
    end
    if unknown then return end
    if amount~=nil then return amount end
    if not unknown then return 0 end
end

local function SelfName(name)
    if not PCS.Public(name) or type(name)~="string" then return false end
    local own=PCS.Read(UnitName,"player")
    if type(own)~="string" then return false end
    if name==own then return true end
    local realm=PCS.Read(GetRealmName)
    return type(realm)=="string" and name==own.."-"..realm:gsub("%s","")
end

local function SelfHealing(id,kind)
    local all=PlayerAmount(id,kind)
    if all==nil or all==0 then return all end
    local guid=PCS.Read(UnitGUID,"player")
    if type(guid)~="string" then return end
    local source=PCS.Read(C_DamageMeter.GetCombatSessionSourceFromID,id,kind,guid)
    if type(source)~="table" or not PCS.Public(source.combatSpells) or type(source.combatSpells)~="table" or
        #source.combatSpells>512 then return end
    local bySpell={}
    for _, spell in ipairs(source.combatSpells) do
        if not PCS.Public(spell) or type(spell)~="table" or not PCS.Number(spell.spellID) then return end
        local detail=spell.combatSpellDetails
        if not PCS.Public(detail) or type(detail)~="table" or not PCS.Public(detail.unitName) or
            type(detail.unitName)~="string" or not PCS.Number(detail.amount) or detail.amount<0 then return end
        local targets=bySpell[spell.spellID] or {};bySpell[spell.spellID]=targets
        targets[detail.unitName]=math.max(targets[detail.unitName] or 0,detail.amount)
    end
    local total,accounted=0,0
    for spell, targets in pairs(bySpell) do
        for name, amount in pairs(targets) do
            accounted=accounted+amount
            if SelfName(name) and not PCS.IsFoodSpell(spell) then total=total+amount end
        end
    end
    -- A partial target breakdown cannot prove that the missing amount was
    -- healed on someone else. Retain the live estimate until it is complete.
    if math.abs(accounted-all)<0.000001 then return total end
end


local function WindowHasGap(key,window)
    local function Has(record)
        local rows=record and record.rowSync and record.rowSync.rows
        local item=rows and rows[key]
        for _,span in ipairs(item and item.spans or {}) do
            if WindowSpanMatches(span,window,true) then return true end
        end
    end
    return Has(PCS.db) or Has(PCS.history and PCS.history.cumulative)
end

local function Abandon(window,reason)
    if window.closed then return end
    window.closed=true
    local lost=false
    for _,key in ipairs(keys) do
        if kinds[key] and (not window.group or not window.group.verified[key]) and WindowHasGap(key,window) and PCS.history and window.historyStart then
            lost=true
            local first,last=window.historyStart,window.historyEnd or PCS.HistoryContext()
            PCS.HistoryGap(key,{hard=reason,spans={}},first)
            if last and (first.session~=last.session or first.level~=last.level) then PCS.HistoryGap(key,{hard=reason,spans={}},last) end
            if last and PCS.history.liveID>=first.session and PCS.history.liveID<=last.session then
                PCS.MarkRowGap(key,reason,nil,true,true)
            end
        end
    end
    if lost then coverage.abandoned=coverage.abandoned+1;PCS.Trace("NATIVE_ABANDON",reason) end
end

function PCS.ResetVerification(preserve)
    if preserve and enabled then return end
    for _,window in ipairs(windows or {}) do Abandon(window,"Native verification was interrupted by a meter reset or verification setting change.") end
    PCS.SyncVerificationReset()
    current,known,windows,groups,byID,seed,opening,early=nil,nil,{},{},{},{},{},{}
    nextPoll,lastEnded,baselineAt,latestID,serial=0,nil,GetTime(),nil,0
    readCursor=0
    kinds={}
    local enum=Enum and Enum.DamageMeterType
    enabled=PCS.db.verifyAfterCombat and C_DamageMeter and enum and
        type(C_DamageMeter.GetAvailableCombatSessions)=="function" and type(C_DamageMeter.GetCombatSessionFromID)=="function" and
        PCS.Number(enum.DamageDone) and PCS.Number(enum.DamageTaken) and PCS.Read(C_DamageMeter.IsDamageMeterAvailable)~=false
    if enabled then
        kinds.damageDone,kinds.damageTaken=enum.DamageDone,enum.DamageTaken
        if PCS.Number(enum.HealingDone) and type(C_DamageMeter.GetCombatSessionSourceFromID)=="function" then kinds.healthRestored=enum.HealingDone end
        known=IDs()
        for id in pairs(known or {}) do seed[id]=true;latestID=math.max(latestID or 0,id) end
    end
    local previous=PCS.nativeHealingVerification
    PCS.nativeHealingVerification=not not (enabled and kinds.healthRestored)
    if previous~=PCS.nativeHealingVerification and PCS.RebaseNativeHealing then PCS.RebaseNativeHealing() end
    PCS.verificationStatus=not PCS.db.verifyAfterCombat and "Disabled" or not enabled and "Native meter unavailable; live totals retained" or
        known and "Ready for the next complete fight" or "Waiting for a native-session baseline"
end

function PCS.SetVerifyAfterCombat(value)
    PCS.db.verifyAfterCombat=not not value
    PCS.ResetVerification();PCS.RefreshUI()
end

local function StartWindow(now)
    if current or not known then return end
    -- Keep a bounded ledger. Completed native sessions retain their applied
    -- offsets until the client evicts them, so revisions cannot add twice.
    if #windows>=maxWindows then
        local old=windows[1]
        if old.group then
            for _,window in ipairs(old.group.windows) do Abandon(window,"The bounded native capture ledger filled before all results were available.") end
            for id in pairs(old.group.nativeIDs) do seed[id]=true;byID[id]=nil end
            for i=#groups,1,-1 do if groups[i]==old.group then table.remove(groups,i) end end
            for i=#windows,1,-1 do if windows[i].group==old.group then table.remove(windows,i) end end
        else Abandon(old,"The bounded native capture ledger filled before a session could be matched.");table.remove(windows,1) end
    end
    local ids={};for id in pairs(known) do ids[id]=true end
    current={started=now,ids=ids,live={damageDone=0,damageTaken=0,healthRestored=0},
        syncRun=PCS.SyncRun(),syncScope=PCS.SyncScope(),syncGeneration=PCS.SyncGeneration(),syncAfter=lastEnded,
        catalogPetGUID=PCS.Read(UnitExists,"pet")==true and PCS.Read(UnitGUID,"pet") or nil,historyStart=PCS.HistoryContext(now)}
    windows[#windows+1]=current
    for _,entry in ipairs(opening) do
        if now-entry.at<=0.5 then
            current.live[entry.kind]=current.live[entry.kind]+entry.amount
            local context=PCS.HistoryContext(entry.at)
            if context and current.historyStart and (context.session~=current.historyStart.session or context.level~=current.historyStart.level) then current.historyStart=context end
        end
    end
    opening={}
    for id,entry in pairs(early) do
        if now-entry.at<=0.5 then Attach(current,id) end
    end
    early={}
    PCS.verificationStatus="Live estimates; waiting for readable native totals"
end

function PCS.VerificationEvent(event,...)
    PCS.SyncCombat(event)
    if event=="DAMAGE_METER_RESET" then PCS.ResetVerification();return end
    if not enabled then return end
    local now=GetTime()
    if event=="DAMAGE_METER_COMBAT_SESSION_UPDATED" then
        local kind,id=...
        if PCS.Number(kind) and (kind==kinds.damageDone or kind==kinds.damageTaken or kind==kinds.healthRestored) then SessionEvent(id) end
    elseif event=="ADDON_RESTRICTION_STATE_CHANGED" then
        -- The event precedes activation. Defer actual reads to PollVerification.
        nextPoll=0
    elseif event=="PLAYER_ENTERING_WORLD" then
        if #windows==0 then
            known=IDs()
            for id in pairs(known or {}) do seed[id]=true;latestID=math.max(latestID or 0,id) end
        end
        nextPoll=now+1
    elseif event=="PLAYER_LOGOUT" then
        for _,window in ipairs(windows) do Abandon(window,"Reload or logout ended a pending native check; its session identity cannot be safely carried into another client session.") end
    elseif event=="PLAYER_REGEN_DISABLED" then StartWindow(now)
    elseif event=="PLAYER_REGEN_ENABLED" then
        lastEnded=now;opening={}
        if current then
            current.ended,current.syncEndScope=now,PCS.SyncScope()
            current.historyEnd=PCS.HistoryContext(now)
            if current.group then Invalidate(current.group);Prepare(current.group) end
            current=nil
            local ids=IDs();if ids then Match(ids);known=ids end
            nextPoll=0
            PCS.verificationStatus="Waiting for readable post-combat totals"
        end
    end
end

local function AllAmounts(group,key,kind)
    local total=0
    for id in pairs(group.nativeIDs) do
        local amount=key=="healthRestored" and SelfHealing(id,kind) or nil
        if key~="healthRestored" then amount=PlayerAmount(id,kind) end
        if not PCS.Number(amount) or amount<0 then return end
        total=total+amount
        if not PCS.Number(total) then return end
    end
    return total
end

local function Reap(ids)
    for i=#groups,1,-1 do
        local group=groups[i]
        local missing=false
        for id in pairs(group.nativeIDs) do
            if ids[id] then group.seenIDs[id]=true
            elseif group.seenIDs[id] then missing=true end
        end
        if missing and not group.active then
            for _,window in ipairs(group.windows) do Abandon(window,"The native session was removed before all supported totals could be verified.") end
            for id in pairs(group.nativeIDs) do seed[id]=true;byID[id]=nil end
            for j=#windows,1,-1 do if windows[j].group==group then table.remove(windows,j) end end
            table.remove(groups,i)
        end
    end
end

function PCS.PollVerification()
    if not enabled or current then return end
    local now=GetTime()
    if now<nextPoll then return end
    nextPoll=now+0.5
    local reason=PCS.NativeRestrictionReason()
    if reason then
        PCS.verificationStatus=reason
        -- Stable samples from before restrictions activated cannot prove a
        -- later result. Start the stability check again after release.
        for _,group in ipairs(groups) do group.probes={} end
        return
    end
    local ids=IDs()
    if not ids then PCS.verificationStatus="Native sessions unavailable; results remain pending";return end
    if not known then
        known=ids
        for id in pairs(ids) do seed[id]=true end
    end
    Match(ids)
    for _,group in ipairs(groups) do Prepare(group) end
    Reap(ids)
    local checked,pendingCount,unmatched=0,0,0
    for _,window in ipairs(windows) do if not window.group and not window.closed then unmatched=unmatched+1 end end
    -- Bound each pass, and rotate so an unreadable old fight cannot starve a
    -- newer capture. All retained ledgers still accept later native revisions.
    local readCount,auditCount=0,0
    local groupCount=#groups
    local first=groupCount>0 and readCursor%groupCount+1 or 1
    for offset=0,groupCount-1 do
        local index=(first+offset-1)%groupCount+1
        local group=groups[index]
        local present=true
        for id in pairs(group.nativeIDs) do if not ids[id] then present=false end end
        local wasComplete=true
        for key in pairs(kinds) do if not group.verified[key] then wasComplete=false;break end end
        if not group.active and group.ended and present and now-group.ended>=1 and now>=(group.nextRead or 0) and
            readCount<4 and (not wasComplete or auditCount<1) then
            readCount=readCount+1;readCursor=index
            if wasComplete then auditCount=auditCount+1 end
            local verified=0
            for _,key in ipairs(keys) do
                local kind=kinds[key]
                if kind then
                    local amount=AllAmounts(group,key,kind)
                    if amount~=nil then
                        local probe=group.probes[key]
                        if not probe or probe.amount~=amount then
                            group.probes[key]={amount=amount,at=now};group.verified[key]=nil
                        elseif now-probe.at>=0.5 then
                            local desired=amount-group.live[key]
                            local correction=desired-(group.applied[key] or 0)
                            if correction~=0 or not group.verified[key] then
                                local updateLive=PCS.HistoryNativeCorrection(key,correction,group)
                                if correction~=0 then
                                    if updateLive then
                                        PCS.db.totals[key]=math.max(0,PCS.db.totals[key]+correction)
                                        PCS.FeedMark("core."..key)
                                    end
                                    coverage.corrections=coverage.corrections+1
                                    PCS.Trace("POST_COMBAT_CORRECTION",key,group.id,correction,amount)
                                end
                                if updateLive then PCS.VerifyRowSync(key,group) end
                            end
                            group.applied[key]=desired;group.verified[key]=true;verified=verified+1
                        end
                    else
                        group.probes[key],group.verified[key]=nil,nil
                    end
                    if not group.verified[key] then pendingCount=pendingCount+1 end
                end
            end
            checked=checked+verified
            local complete=true
            for key in pairs(kinds) do if not group.verified[key] then complete=false end end
            group.nextRead=now+(complete and (group.eventLinked and 30 or 1) or 0.5)
            if verified>0 and PCS.CatalogNativeFight then PCS.CatalogNativeFight(group) end
        else
            for key in pairs(kinds) do
                if group.verified[key] then checked=checked+1 else pendingCount=pendingCount+1 end
            end
        end
    end
    if pendingCount>0 then PCS.verificationStatus="Waiting for readable native results; "..pendingCount.." pending checks"
    elseif unmatched>0 then PCS.verificationStatus="No unique native fight match; captures retained pending session updates"
    elseif checked>0 then PCS.verificationStatus="Native totals checked for "..checked.." rows in captured sessions"
    elseif #windows==0 then PCS.verificationStatus="Ready for the next complete fight" end
    known=ids
    for id,entry in pairs(early) do if now-entry.at>0.5 then early[id]=nil end end
    for i=#opening,1,-1 do if now-opening[i].at>0.5 then table.remove(opening,i) end end
end

function PCS.InitializeVerification()
    PCS.ResetVerification()
    local frame=CreateFrame("Frame");PCS.verificationFrame=frame
    frame:SetScript("OnEvent",function(_,event,...) PCS.VerificationEvent(event,...) end)
    for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","PLAYER_LOGOUT","DAMAGE_METER_RESET",
        "DAMAGE_METER_COMBAT_SESSION_UPDATED","ADDON_RESTRICTION_STATE_CHANGED"}) do
        local ok=pcall(frame.RegisterEvent,frame,event)
        if event=="DAMAGE_METER_COMBAT_SESSION_UPDATED" then coverage.listener=ok end
    end
end
