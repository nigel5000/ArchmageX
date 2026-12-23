local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
-- Recovery is a replay-only view of the existing archive. No historical
-- XP/milestone records or timestamps are rewritten.
local cached,portraitCache,questieCache,archivedKillsCache,archivedTrainingCache={},{},{},{},{}
local models,modelUnavailable={},false
local maxModels,modelWait=4,1.25
local function Table(value) return PCS.Public(value) and type(value)=="table" end
local function Name(value) return PCS.KillPortraitName(value) end
local function ID(value) return PCS.ValidKillPortrait(value) end
local function Number(value) return PCS.Number(value) and value or nil end

local function Observe(mapping,key,value)
    if not key or not value then return end
    if mapping[key]==nil then mapping[key]=value
    elseif mapping[key]~=value then mapping[key]=false end
end

function PCS.JourneyKillAwardKey(level,at,progress,amount,carry)
    if not Number(level) or not Number(at) or not Number(progress) or
        not Number(amount) or not Number(carry) then return end
    -- WoW's numeric string conversion is not a stable join key across
    -- decoded archive tokens and native/saved numeric fields.
    return {level=math.floor(level+.5),at=math.floor(at*100+.5),
        progress=math.floor(math.min(1,progress)*1000000+.5),
        amount=math.floor(amount+.5),carry=math.floor(carry+.5)}
end

local function Child(parent,key,create)
    local row=parent and parent[key]
    if not row and create and parent then row={};parent[key]=row end
    return row
end

local function Bucket(index,key,create)
    if not key then return end
    local level=Child(index,key.level,create)
    local progress=Child(level,key.progress,create)
    local amount=Child(progress,key.amount,create)
    return Child(amount,key.carry,create)
end

local function StoreAward(index,key,name,display)
    local bucket=Bucket(index.awards,key,true)
    bucket.times=bucket.times or {}
    local old=bucket.times[key.at]
    if old==nil then
        local row={name=name,display=display}
        bucket.times[key.at]=row
        bucket.count=(bucket.count or 0)+1
        bucket.unique=bucket.count==1 and row or nil
    elseif old and (old.name~=name or old.display and display and old.display~=display) then
        bucket.times[key.at]=false
        bucket.unique=nil
    elseif old and display then old.display=display end
end

local function MatchAward(job,key)
    local bucket=Bucket(job.index.awards,key,false)
    if not bucket then return end
    local exact=bucket.times[key.at]
    if exact then job.matched=job.matched+1;job.matchedLevels[key.level]=(job.matchedLevels[key.level] or 0)+1;return exact end
    if exact==false then return end
    local replayBucket=Bucket(job.alternates,key,false)
    if bucket.count==1 and bucket.unique and replayBucket and replayBucket.count==1 then
        job.alternateMatched=job.alternateMatched+1
        job.matchedLevels[key.level]=(job.matchedLevels[key.level] or 0)+1
        return bucket.unique
    end
end

local function BlockText(block)
    if PCS.EventBlockText then return PCS.EventBlockText(block) end
    return Table(block) and Table(block.text) and block.text or nil
end

local function FindBlockTextID(block,target)
    if PCS.EventBlockFindText then return PCS.EventBlockFindText(block,target) end
    if not Table(block) or not Table(block.text) then return end
    for idx,value in ipairs(block.text) do
        if value==target then return idx end
    end
end

local function Value(text,token)
    if type(token)~="string" or token=="" then return end
    local prefix=token:sub(1,1)
    if prefix=="n" then return Number(tonumber(token:sub(2))) end
    if prefix=="s" then
        local index=tonumber(token:sub(2))
        local value=index and text[index]
        if PCS.Public(value) and type(value)=="string" then return value end
    end
end

local function AddRow(index,text,row)
    if not PCS.Public(row) or type(row)~="string" then return end
    local kindID=tonumber(row:match("^[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,([^,]+),"))
    local kind=kindID and text[kindID]
    if kind~="npc_seen" and kind~="npc_kill" and kind~="xp_award" and kind~="outgoing" then return end
    local fields={}
    for field in (row..","):gmatch("([^,]*),") do fields[#fields+1]=field end
    if kind=="xp_award" then
        if Value(text,fields[8])~=1 then return end
        index.stats.xp=index.stats.xp+1
        local key=PCS.JourneyKillAwardKey(Value(text,fields[11]),Value(text,fields[12]),
            Value(text,fields[13]),Value(text,fields[9]),Value(text,fields[10]))
        local name=Name(Value(text,fields[14]))
        local display=ID(Value(text,fields[15]))
        if not key or not name and not display then return end
        index.stats.named=index.stats.named+(name and 1 or 0)
        if name then index.stats.levels[key.level]=(index.stats.levels[key.level] or 0)+1 end
        Observe(index.observed,name,display)
        StoreAward(index,key,name,display)
    else
        -- Outgoing samples also retained readable NPC identity, even when
        -- the separate NPC catalog lacked a readable name/level record.
        local offset=kind=="outgoing" and 16 or 8
        local id,name=ID(Value(text,fields[offset])),Name(Value(text,fields[offset+1]))
        if not id or not name then return end
        index.stats[kind]=index.stats[kind]+1
        Observe(index.names,name,id)
        if kind=="npc_kill" then
            local level,ms=Number(tonumber(fields[3])),Number(tonumber(fields[4]))
            if level and ms then
                local levelKills=Child(index.kills,level,true)
                local kills=Child(levelKills,name,true)
                local bucket=math.floor(ms/1000)
                local list=kills[bucket]
                if not list then list={};kills[bucket]=list end
                list[#list+1]={ms/1000,id}
            end
        end
    end
end

local function ScanBlock(index,block)
    if not Table(block) then return end
    if not (FindBlockTextID(block,"npc_seen") or FindBlockTextID(block,"npc_kill")
        or FindBlockTextID(block,"xp_award") or FindBlockTextID(block,"outgoing")) then return end
    local text=BlockText(block)
    if not Table(text) then return end
    if PCS.Public(block.data) and type(block.data)=="string" then
        for row in block.data:gmatch("[^\n]+") do AddRow(index,text,row) end
    elseif Table(block.pending) then
        for _,row in ipairs(block.pending) do AddRow(index,text,row) end
    end
end

-- Older PCS releases retained seen rare NPC IDs in the catalog before
-- timestamped event logging existed. Only named rare milestones can use
-- that aggregate as identity evidence; it cannot identify old ordinary XP.
local function LegacyRareNames()
    local names={}
    local db=PersonalCombatStatsDB
    if not Table(db) then return names end
    local function Add(owner)
        local catalog=Table(owner) and owner.catalog
        local maps=Table(catalog) and catalog.maps
        local rares=Table(maps) and maps.rares
        if not Table(rares) then return end
        for key in pairs(rares) do
            if PCS.Public(key) and type(key)=="string" then
                local text,id=key:match("^(.-) %[(%d+)%]$")
                local name,number=Name(text),ID(tonumber(id))
                if name and number then
                    local prior=names[name]
                    if prior==nil then names[name]=number
                    elseif prior~=number then names[name]=false end
                end
            end
        end
    end
    Add(db)
    local history=Table(db.history) and db.history
    if history then
        Add(history.cumulative)
        if Table(history.levels) then for _,record in pairs(history.levels) do Add(record) end end
    end
    return names
end

local function ResolveNPC(index,event,name,rareNames)
    if not name then return end
    local known=index.names[name]
    if event[2]==PCS.levelMilestoneKind.rare then
        local legacy=rareNames[name]
        if known==nil then known=legacy
        elseif legacy~=nil and known~=legacy then known=false end
    end
    if known then return known end
    local kills=Child(Child(index.kills,event[3]),name)
    local close
    if kills and Number(event.localAt) then
        -- Time alone is never sufficient. An exact name plus nearby level
        -- clock credit can separate NPC IDs that share a name.
        for second=math.floor(event.localAt-2),math.floor(event.localAt+2) do
            for _,kill in ipairs(kills[second] or {}) do
                if math.abs(kill[1]-event.localAt)<=2 then
                    if close and close~=kill[2] then return end
                    close=kill[2]
                end
            end
        end
    end
    return close
end

local function StopModel(slot)
    if not slot then return end
    if slot.frame then
        pcall(slot.frame.ClearModel,slot.frame)
        slot.frame:Hide()
    end
    slot.id,slot.started,slot.lastValue=nil,nil,nil
end

function PCS.StopJourneyKillModels()
    for _,slot in ipairs(models) do StopModel(slot) end
end

local function EnsureModel(index,frame)
    if modelUnavailable then return end
    local slot=models[index]
    if slot then return slot end
    local model=PCS.Read(CreateFrame,"PlayerModel",nil,UIParent)
    if not model or type(model.SetCreature)~="function" or type(model.ClearModel)~="function" or
        type(model.GetDisplayInfo)~="function" then modelUnavailable=true;return end
    -- The prior unshown, unsized model could be culled before the client
    -- queried/loaded its appearance. Keep a tiny shown model BEHIND the
    -- open replay dialog, not visible in the game world.
    model:SetSize(2,2)
    model:SetFrameStrata("BACKGROUND")
    model:SetPoint("CENTER",frame,"CENTER",0,0)
    model:EnableMouse(false)
    model:Hide()
    slot={frame=model};models[index]=slot
    return slot
end

local function FinishID(job,id,display,reason)
    job.resolved=job.resolved+1
    if display then
        portraitCache[id]=display
        job.modelSuccess=job.modelSuccess+1
        for _,event in ipairs(job.waiting[id] or {}) do
            event.portrait=display;event.recoveredPortrait=true;event.recoveryReason="NPC default appearance"
        end
    else
        job.modelFailed=job.modelFailed+1
        for _,event in ipairs(job.waiting[id] or {}) do event.recoveryReason=reason end
    end
    job.waiting[id]=nil
    return display~=nil
end

local function IsNPCEvent(event)
    local key=PCS.levelMilestoneTypes[event[2]].key
    return key=="killXP" or key=="killNoXP" or key=="rare" or key=="dungeon" or key=="raid" or key=="worldBoss"
end

local function BlockStamp(block)
    if not Table(block) then return 0 end
    if PCS.Public(block.data) and type(block.data)=="string" then return #block.data end
    if Table(block.pending) then return #block.pending end
    return 0
end

function PCS.JourneyArchivedNPCKills()
    local archive=PCS.db and PCS.db.eventHistory
    if not Table(archive) or archive.schema~=1 or not Table(archive.blocks) then return {} end
    local blocks=archive.blocks
    local count=#blocks
    if count==0 then
        archivedKillsCache={archive=archive,closedCount=0,tailBlock=nil,tailRowsScanned=0,tailDataLen=nil,byLevel={}}
        return archivedKillsCache.byLevel
    end
    local last=blocks[count]
    local function ScanRow(byLevel,text,killKindID,row)
        if not PCS.Public(row) or type(row)~="string" then return end
        local lvlStr,msStr,kindStr=row:match("^[^,]*,[^,]*,([^,]*),([^,]*),[^,]*,([^,]+),")
        if tonumber(kindStr)~=killKindID then return end
        local lvl=Number(tonumber(lvlStr))
        local ms=Number(tonumber(msStr))
        if not lvl or not ms or ms<0 then return end
        local fields={}
        for field in (row..","):gmatch("([^,]*),") do fields[#fields+1]=field end
        local npcID=ID(Value(text,fields[8]))
        local name=Name(Value(text,fields[9]))
        local rank=Value(text,fields[11])
        local family=Value(text,fields[12])
        if not name or family=="Critter" then return end
        local list=byLevel[lvl]
        if not list then list={};byLevel[lvl]=list end
        list[#list+1]={at=ms/1000,id=npcID,name=name,rank=rank}
    end
    local function ScanBlock(byLevel,block,skipRows)
        if not Table(block) then return skipRows or 0,nil end
        local skip=skipRows or 0
        local killKindID=FindBlockTextID(block,"npc_kill")
        if PCS.Public(block.data) and type(block.data)=="string" then
            local dataLen=#block.data
            if not killKindID then
                local total=0
                for _ in block.data:gmatch("[^\n]+") do total=total+1 end
                return total,dataLen
            end
            local text=BlockText(block)
            if not Table(text) then return skip,dataLen end
            local rowIdx=0
            for row in block.data:gmatch("[^\n]+") do
                rowIdx=rowIdx+1
                if rowIdx>skip then ScanRow(byLevel,text,killKindID,row) end
            end
            return rowIdx,dataLen
        elseif Table(block.pending) then
            local pendingLen=#block.pending
            if killKindID and pendingLen>skip then
                local text=BlockText(block)
                if Table(text) then
                    for r=skip+1,pendingLen do ScanRow(byLevel,text,killKindID,block.pending[r]) end
                end
            end
            return pendingLen,nil
        end
        return skip,nil
    end
    local cache=archivedKillsCache
    if cache.archive==archive and cache.byLevel and cache.closedCount and count>=cache.closedCount+1 then
        local byLevel=cache.byLevel
        if count==cache.closedCount+1 and last==cache.tailBlock then
            if PCS.Public(last.data) and type(last.data)=="string" then
                if cache.tailDataLen==#last.data then return byLevel end
                local rowsScanned,dataLen=ScanBlock(byLevel,last,cache.tailRowsScanned)
                cache.tailRowsScanned,cache.tailDataLen=rowsScanned,dataLen
                return byLevel
            elseif Table(last.pending) then
                local pendingLen=#last.pending
                if cache.tailDataLen==nil and cache.tailRowsScanned==pendingLen then return byLevel end
                if cache.tailDataLen==nil and pendingLen>cache.tailRowsScanned then
                    local rowsScanned=ScanBlock(byLevel,last,cache.tailRowsScanned)
                    cache.tailRowsScanned=rowsScanned
                    return byLevel
                end
            end
        elseif count>cache.closedCount+1 and cache.tailBlock and blocks[cache.closedCount+1]==cache.tailBlock then
            -- Finish any remaining unscanned rows in the previously-active tail block,
            -- then scan only newly appended blocks without re-reading immutable history.
            local prevTail=cache.tailBlock
            if not (PCS.Public(prevTail.data) and type(prevTail.data)=="string" and cache.tailDataLen==#prevTail.data) then
                ScanBlock(byLevel,prevTail,cache.tailRowsScanned)
            end
            for i=cache.closedCount+2,count-1 do
                ScanBlock(byLevel,blocks[i],0)
            end
            local tailRows,tailDataLen=ScanBlock(byLevel,last,0)
            cache.closedCount=count-1
            cache.tailBlock=last
            cache.tailRowsScanned=tailRows
            cache.tailDataLen=tailDataLen
            return byLevel
        end
    end
    local byLevel={}
    for i=1,count-1 do
        ScanBlock(byLevel,blocks[i],0)
    end
    local tailRows,tailDataLen=ScanBlock(byLevel,last,0)
    archivedKillsCache={
        archive=archive,closedCount=count-1,tailBlock=last,
        tailRowsScanned=tailRows,tailDataLen=tailDataLen,byLevel=byLevel,
    }
    return byLevel
end

local function IsPreClassTrainerVersion(ver)
    if not (PCS.Public(ver) and type(ver)=="string") or ver=="" then return true end
    local maj,min,patch=ver:match("^(%d+)%.(%d+)%.(%d+)")
    if not maj then return true end
    maj,min,patch=tonumber(maj),tonumber(min),tonumber(patch)
    return maj<1 or (maj==1 and (min<0 or (min==0 and patch<57)))
end

function PCS.JourneyArchivedTraining()
    local archive=PCS.db and PCS.db.eventHistory
    if not Table(archive) or archive.schema~=1 or not Table(archive.blocks) then return {} end
    local blocks=archive.blocks
    local count=#blocks
    local last=blocks[count]
    local cache=archivedTrainingCache
    if cache.archive==archive and cache.byLevel and cache.scannedCount then
        if count==cache.scannedCount then
            if not cache.tailIsPre or (last==cache.tailBlock and BlockStamp(last)==cache.tailStamp) then
                return cache.byLevel
            end
        elseif count>cache.scannedCount and (not cache.tailIsPre or (blocks[cache.scannedCount]==cache.tailBlock and BlockStamp(cache.tailBlock)==cache.tailStamp)) then
            local anyAdded=false
            local touched
            local function ScanRow(text,moneyKindID,row)
                if not PCS.Public(row) or type(row)~="string" then return end
                local lvlStr,msStr,kindStr=row:match("^[^,]*,[^,]*,([^,]*),([^,]*),[^,]*,([^,]+),")
                if tonumber(kindStr)~=moneyKindID then return end
                local lvl=Number(tonumber(lvlStr))
                local ms=Number(tonumber(msStr))
                if not lvl or not ms or ms<0 then return end
                local fields={}
                for field in (row..","):gmatch("([^,]*),") do fields[#fields+1]=field end
                if Value(text,fields[8])~="moneyTraining" then return end
                local copper=Number(Value(text,fields[9]))
                if not copper or copper<=0 or copper~=math.floor(copper) then return end
                if Value(text,fields[10])~="lost" then return end
                local list=cache.byLevel[lvl]
                if not list then list={};cache.byLevel[lvl]=list end
                list[#list+1]={at=ms/1000,copper=copper}
                anyAdded=true
                touched=touched or {}
                touched[lvl]=true
            end
            for i=cache.scannedCount+1,count do
                local block=blocks[i]
                if Table(block) and IsPreClassTrainerVersion(block.trackerVersion) then
                    local moneyKindID=FindBlockTextID(block,"money_source")
                    if moneyKindID and FindBlockTextID(block,"moneyTraining") then
                        local text=BlockText(block)
                        if Table(text) then
                            if PCS.Public(block.data) and type(block.data)=="string" then
                                for row in block.data:gmatch("[^\n]+") do ScanRow(text,moneyKindID,row) end
                            elseif Table(block.pending) then
                                for _,row in ipairs(block.pending) do ScanRow(text,moneyKindID,row) end
                            end
                        end
                    end
                end
            end
            if anyAdded and touched then
                for lvl in pairs(touched) do
                    table.sort(cache.byLevel[lvl],function(a,b) return a.at<b.at end)
                end
            end
            local tailIsPre=Table(last) and IsPreClassTrainerVersion(last.trackerVersion) or false
            cache.scannedCount=count
            cache.tailIsPre=tailIsPre
            cache.tailBlock=tailIsPre and last or nil
            cache.tailStamp=tailIsPre and BlockStamp(last) or nil
            return cache.byLevel
        end
    end
    local byLevel={}
    local function ScanRow(text,moneyKindID,row)
        if not PCS.Public(row) or type(row)~="string" then return end
        local lvlStr,msStr,kindStr=row:match("^[^,]*,[^,]*,([^,]*),([^,]*),[^,]*,([^,]+),")
        if tonumber(kindStr)~=moneyKindID then return end
        local lvl=Number(tonumber(lvlStr))
        local ms=Number(tonumber(msStr))
        if not lvl or not ms or ms<0 then return end
        local fields={}
        for field in (row..","):gmatch("([^,]*),") do fields[#fields+1]=field end
        if Value(text,fields[8])~="moneyTraining" then return end
        local copper=Number(Value(text,fields[9]))
        if not copper or copper<=0 or copper~=math.floor(copper) then return end
        if Value(text,fields[10])~="lost" then return end
        local list=byLevel[lvl]
        if not list then list={};byLevel[lvl]=list end
        list[#list+1]={at=ms/1000,copper=copper}
    end
    for i=1,count do
        local block=blocks[i]
        if Table(block) and IsPreClassTrainerVersion(block.trackerVersion) then
            local moneyKindID=FindBlockTextID(block,"money_source")
            if moneyKindID and FindBlockTextID(block,"moneyTraining") then
                local text=BlockText(block)
                if Table(text) then
                    if PCS.Public(block.data) and type(block.data)=="string" then
                        for row in block.data:gmatch("[^\n]+") do ScanRow(text,moneyKindID,row) end
                    elseif Table(block.pending) then
                        for _,row in ipairs(block.pending) do ScanRow(text,moneyKindID,row) end
                    end
                end
            end
        end
    end
    for _,list in pairs(byLevel) do
        table.sort(list,function(a,b) return a.at<b.at end)
    end
    local tailIsPre=Table(last) and IsPreClassTrainerVersion(last.trackerVersion) or false
    archivedTrainingCache={
        archive=archive,scannedCount=count,
        tailIsPre=tailIsPre,tailBlock=tailIsPre and last or nil,
        tailStamp=tailIsPre and BlockStamp(last) or nil,
        byLevel=byLevel,
    }
    return byLevel
end

function PCS.StartJourneyKillRecovery(frame)
    PCS.StopJourneyKillModels()
    frame.killRecovery,frame.killRecoveryReport=nil,nil
    local needsRecovery,hasDirectID=false,false
    local observed,alternates={},{}
    for _,event in ipairs(frame.data.events) do
        if IsNPCEvent(event) then
            if not event.portrait or not event[4] then needsRecovery=true end
            if ID(event.recoveryNPC) then hasDirectID=true end
            Observe(observed,Name(event[4]),ID(event.portrait))
            if event.killKey then
                local bucket=Bucket(alternates,event.killKey,true)
                bucket.count=(bucket.count or 0)+1
            end
        end
    end
    if not needsRecovery then frame.killRecoveryReport={phase="Complete",reason="No NPC events need recovery"};return end
    local archive=PCS.db and PCS.db.eventHistory
    local rareNames=LegacyRareNames()
    if not Table(archive) or archive.schema~=1 or not Table(archive.blocks) then archive=nil end
    local blocks=archive and archive.blocks or {}
    local last=blocks[#blocks]
    if #blocks==0 and not next(rareNames) and not next(observed) and not Table(LibQuestieDB) and not hasDirectID then
        frame.killRecoveryReport={phase="Complete",reason="No historical archive, legacy rare catalog or recorded portraits"}
        return
    end
    local stamp=Table(last) and (type(last.data)=="string" and #last.data or Table(last.pending) and #last.pending or 0) or 0
    local reused=cached.archive==archive and cached.count==#blocks and cached.last==last and cached.stamp==stamp
    frame.killRecovery={data=frame.data,archive=archive,blocks=blocks,count=#blocks,last=last,stamp=stamp,
        index=reused and cached.index or {awards={},names={},kills={},observed={},stats={xp=0,named=0,npc_seen=0,npc_kill=0,outgoing=0,levels={}}},phase=reused and "attach" or "scan",
        block=reused and (#blocks+1) or 1,event=1,queue={},waiting={},resolve=1,rareNames=rareNames,observed=observed,alternates=alternates,
        clock=0,resolved=0,modelSuccess=0,modelFailed=0,matched=0,alternateMatched=0,fromObserved=0,identity=0,cachedPortraits=0,
        questieWaiting={},questieMatched=0,questieChecked=0,questieStatus="Not needed",matchedLevels={}}
end

local function QueueNPC(job,event,id)
    event.recoveryNPC=id
    local display=portraitCache[id]
    if display then
        event.portrait=display;event.recoveredPortrait=true;event.recoveryReason="Cached NPC appearance"
        job.cachedPortraits=job.cachedPortraits+1
        return true
    end
    local waiting=job.waiting[id]
    if not waiting then
        waiting={};job.waiting[id]=waiting;job.queue[#job.queue+1]=id
    end
    waiting[#waiting+1]=event
    event.recoveryReason="Waiting for NPC model"
    return false
end

-- Optional read-only identity enrichment from the installed Forever
-- QuestieDB catalog; use only a single exact-name ID, never pick an
-- arbitrary candidate among several. Do not make Questie a requirement.
local function StartQuestie(job)
    if not next(job.questieWaiting) then job.phase="resolve";return end
    local db=Table(LibQuestieDB) and LibQuestieDB.Npc
    local function Unavailable(reason)
        job.questieStatus=reason
        for _,events in pairs(job.questieWaiting) do
            for _,event in ipairs(events) do event.recoveryReason="No recorded NPC ID; QuestieDB unavailable" end
        end
        job.questieWaiting={};job.phase="resolve"
    end
    if not Table(db) then Unavailable("Not installed / unavailable");return end
    local ids=PCS.Read(db.GetAllIds)
    local getName=type(db.name)=="function" and db.name or
        type(db.Get)=="function" and function(id) return db.Get(id,"name") end
    if not Table(ids) or not getName then Unavailable("NPC enumeration unavailable");return end
    job.questieIDs,job.questieName,job.questieAt,job.questieCandidates=ids,getName,1,{}
    job.questieStatus="Scanning NPC names";job.phase="catalog"
end

local function FinishQuestie(job)
    for name,events in pairs(job.questieWaiting) do
        local id=questieCache[name]
        if id==nil then id=job.questieCandidates and job.questieCandidates[name] or false;questieCache[name]=id end
        if id then
            for _,event in ipairs(events) do
                job.questieMatched=job.questieMatched+1
                if QueueNPC(job,event,id) then job.questieChanged=true end
            end
        else
            for _,event in ipairs(events) do event.recoveryReason="No unique NPC ID in QuestieDB" end
        end
    end
    job.questieWaiting={};job.questieIDs,job.questieCandidates=nil,nil
    job.questieStatus="Complete";job.phase="resolve"
end

-- Bounded work while the Journey window is visible; never scans on login or
-- during ordinary recording. Returns changed presentation, job completed.
function PCS.PumpJourneyKillRecovery(frame,dt)
    local job=frame.killRecovery
    if not job or job.data~=frame.data then return false,false end
    job.clock=job.clock+(Number(dt) or .016)
    local changed=false
    if job.phase=="scan" then
        local last=math.min(job.count,job.block+3)
        for i=job.block,last do ScanBlock(job.index,job.blocks[i]) end
        job.block=last+1
        if job.block>job.count then
            cached={archive=job.archive,count=job.count,last=job.last,stamp=job.stamp,index=job.index}
            job.phase="attach"
        end
        return false,false
    end
    if job.phase=="attach" then
        local events=job.data.events
        local last=math.min(#events,job.event+255)
        for i=job.event,last do
            local event=events[i]
            if IsNPCEvent(event) then
                local award=event.killKey and MatchAward(job,event.killKey)
                if award and (not event[4] or not award.name or event[4]==award.name) then
                    if not event[4] and award.name then event[4]=award.name;changed=true end
                    if not event.portrait and award.display then event.portrait=award.display;event.recoveryReason="Archived appearance";changed=true end
                end
                if not event.portrait then
                    local name=Name(event[4])
                    local id=ID(event.recoveryNPC) or ResolveNPC(job.index,event,name,job.rareNames)
                    event.recoveryNPC=id
                    if id then job.identity=job.identity+1 end
                    local recorded=name and job.observed[name]
                    local archived=name and job.index.observed[name]
                    if recorded==nil then recorded=archived
                    elseif archived~=nil and recorded~=archived then recorded=false end
                    if recorded and job.index.names[name]~=false and job.rareNames[name]~=false then
                        event.portrait=recorded;event.recoveredPortrait=true;event.recoveryReason="Matching recorded portrait"
                        job.fromObserved=job.fromObserved+1;changed=true
                    elseif id then
                        if QueueNPC(job,event,id) then changed=true end
                    elseif name and job.index.names[name]==nil and job.rareNames[name]~=false then
                        local catalogID=questieCache[name]
                        if catalogID then
                            job.questieMatched=job.questieMatched+1
                            if QueueNPC(job,event,catalogID) then changed=true end
                        elseif catalogID==false then
                            event.recoveryReason="No unique NPC ID in QuestieDB"
                        else
                            local pending=job.questieWaiting[name] or {};job.questieWaiting[name]=pending
                            pending[#pending+1]=event
                            event.recoveryReason="No recorded NPC ID; checking optional NPC catalog"
                        end
                    else event.recoveryReason=name and "No unique NPC ID / recorded portrait" or "No archived kill name" end
                end
            end
        end
        job.event=last+1
        if job.event>#events then StartQuestie(job) end
    end
    if job.phase=="catalog" then
        local last=math.min(#job.questieIDs,job.questieAt+199)
        for i=job.questieAt,last do
            local id=ID(job.questieIDs[i])
            local name=id and Name(PCS.Read(job.questieName,id))
            if name and job.questieWaiting[name] then Observe(job.questieCandidates,name,id) end
            job.questieChecked=job.questieChecked+1
        end
        job.questieAt=last+1
        if job.questieAt>#job.questieIDs then
            FinishQuestie(job)
            if job.questieChanged then changed=true end
        end
    end
    if job.phase=="resolve" then
        -- Allow several independent client model queries to load
        -- asynchronously. Start at most two per update; never block gameplay.
        for _,slot in ipairs(models) do
            if slot.id then
                local display=ID(PCS.Read(slot.frame.GetDisplayInfo,slot.frame))
                if display or job.clock-slot.started>=modelWait then
                    if FinishID(job,slot.id,display,"Client did not return a display ID") then changed=true end
                    StopModel(slot)
                end
            end
        end
        local starts=0
        for index=1,maxModels do
            if starts>=2 or job.resolve>#job.queue then break end
            local slot=EnsureModel(index,frame)
            if not slot then
                local id=job.queue[job.resolve]
                FinishID(job,id,nil,"Native SetCreature/GetDisplayInfo unavailable")
                job.resolve=job.resolve+1;starts=starts+1
            elseif not slot.id then
                local id=job.queue[job.resolve]
                job.resolve=job.resolve+1;starts=starts+1
                local cleared=pcall(slot.frame.ClearModel,slot.frame)
                slot.frame:Show()
                if cleared and pcall(slot.frame.SetCreature,slot.frame,id) then
                    slot.id,slot.started=id,job.clock
                    local display=ID(PCS.Read(slot.frame.GetDisplayInfo,slot.frame))
                    if display then
                        if FinishID(job,id,display) then changed=true end
                        StopModel(slot)
                    end
                else
                    FinishID(job,id,nil,"SetCreature rejected the NPC ID")
                    StopModel(slot)
                end
            end
        end
        if job.resolved>=#job.queue then
            job.phase="Complete";frame.killRecoveryReport=job;frame.killRecovery=nil
            PCS.StopJourneyKillModels()
            return changed,true
        end
    end
    return changed,false
end


function PCS.JourneyKillRecoveryText(frame)
    local job=frame and (frame.killRecovery or frame.killRecoveryReport)
    local events=frame and frame.data and frame.data.events or {}
    local npc,names,portraits,recovered,pvp=0,0,0,0,0
    local reasons,examples,levels,recoveredExamples={},{},{},{}
    for _,e in ipairs(events) do
        if IsNPCEvent(e) then
            npc=npc+1
            local level=levels[e[3]] or {total=0,portraits=0,recovered=0};levels[e[3]]=level
            level.total=level.total+1
            if e[4] then names=names+1 end
            if e.portrait then portraits=portraits+1;level.portraits=level.portraits+1 end
            if e.recoveredPortrait or e.recoveryReason=="Archived appearance" then
                recovered=recovered+1;level.recovered=level.recovered+1
                if #recoveredExamples<8 then
                    local label="Level "..e[3].." | "..(e[4] or "Unnamed").." | Display "..tostring(e.portrait)
                    if not recoveredExamples[label] then recoveredExamples[label]=true;recoveredExamples[#recoveredExamples+1]=label end
                end
            end
            if not e.portrait then
                local reason=e.recoveryReason or (e[4] and "Not processed / no identity" or "No recorded name")
                reasons[reason]=(reasons[reason] or 0)+1
                if e[4] then
                    local label=e[4].." | NPC "..tostring(e.recoveryNPC or "unknown").." | "..reason
                    if not examples[label] and #examples<12 then examples[label]=true;examples[#examples+1]=label end
                end
            end
        elseif e[2]==PCS.levelMilestoneKind.pvp then pvp=pvp+1 end
    end
    local version=PCS.Read(GetBuildInfo) or "unknown"
    local out={"Level Tracker "..PCS.version.." - Journey Kill Portrait Report",
        "Client: "..tostring(version).." | Native portrait API: "..type(SetPortraitTextureFromCreatureDisplayID),
        "Recovery: "..(job and job.phase or "Not started"),
        "NPC replay markers: "..npc.." | Named: "..names.." | With display ID: "..portraits.." | Recovered: "..recovered,
        "PvP markers: "..pvp.." | Native portrait draw calls succeeded: "..(PCS.killPortraitRenderOK or 0)..
            " | Failed: "..(PCS.killPortraitRenderFailed or 0)}
    if job and job.reason then out[#out+1]=job.reason end
    if job and job.index then
        local s=job.index.stats
        local unique,ambiguous,rares=0,0,0
        for _,id in pairs(job.index.names) do if id then unique=unique+1 else ambiguous=ambiguous+1 end end
        for _,id in pairs(job.rareNames) do if id then rares=rares+1 end end
        out[#out+1]="Archive blocks: "..job.count.." | Scanned: "..math.min(job.count,job.block-1)
        out[#out+1]="Archived kill XP awards: "..s.xp.." | Named: "..s.named
        out[#out+1]="Identity observations: npc_seen "..s.npc_seen..", npc_kill "..s.npc_kill..", outgoing "..s.outgoing
        out[#out+1]="Unique NPC names: "..unique.." | Ambiguous: "..ambiguous.." | Older rare catalog: "..rares
        out[#out+1]="Matched XP awards: exact "..job.matched..", unique XP signature "..job.alternateMatched
        local coverage={}
        for level=1,PCS.levelTripCap do
            if s.levels[level] then coverage[#coverage+1]="L"..level..": "..(job.matchedLevels[level] or 0).."/"..s.levels[level] end
        end
        if #coverage>0 then out[#out+1]="Archive XP matches by level: "..table.concat(coverage,", ") end
        out[#out+1]="Matched NPC IDs: "..job.identity.." | Matching recorded appearance: "..job.fromObserved..
            " | Cached appearance: "..job.cachedPortraits
        out[#out+1]="QuestieDB: "..job.questieStatus.." | Matched markers: "..job.questieMatched.." | NPC entries checked: "..job.questieChecked
        out[#out+1]="Native model queries: "..job.resolved.."/"..#job.queue.." | Successful: "..job.modelSuccess.." | Failed: "..job.modelFailed
    end
    out[#out+1]=""
    out[#out+1]="Levels with portraits (available / total, retroactive):"
    local found=false
    for level=1,PCS.levelTripCap do
        local row=levels[level]
        if row and row.portraits>0 then
            out[#out+1]="Level "..level..": "..row.portraits.."/"..row.total.." ("..row.recovered.." recovered)"
            found=true
        end
    end
    if not found then out[#out+1]="None" end
    if #recoveredExamples>0 then
        out[#out+1]="";out[#out+1]="Examples of recovered markers:"
        for _,label in ipairs(recoveredExamples) do out[#out+1]=label end
    end
    out[#out+1]="";out[#out+1]="Unresolved markers by reason:"
    local keys={}
    for reason in pairs(reasons) do keys[#keys+1]=reason end
    table.sort(keys)
    for _,reason in ipairs(keys) do out[#out+1]=reason..": "..reasons[reason] end
    if #keys==0 then out[#out+1]="None" end
    if #examples>0 then
        out[#out+1]="";out[#out+1]="Examples of unresolved named markers:"
        for _,label in ipairs(examples) do out[#out+1]=label end
    end
    return table.concat(out,"\n")
end

local reportWindow
function PCS.OpenJourneyKillReport()
    local replay=LevelTrackerJourneyReplay
    if not replay or not replay:IsShown() then PCS.OpenJourneyReplay();replay=LevelTrackerJourneyReplay end
    if not replay then return end
    local f=reportWindow
    if not f then
        local UI=PCS.UI
        local C=UI.C
        f=CreateFrame("Frame","LevelTrackerKillReport",UIParent)
        reportWindow=f
        f:SetSize(720,450);f:SetPoint("CENTER",UIParent,"CENTER",0,0)
        f:SetFrameStrata("FULLSCREEN_DIALOG");UI.Level(f,300,0);f:SetClampedToScreen(true);f:EnableMouse(true)
        if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
        PCS.UIPanel(f,.99,{crown=true,corners=true,headerH=38,footerH=42})
        local title=PCS.UIFont(f,"JOURNEY KILL PORTRAIT REPORT",14.5);title:SetPoint("TOPLEFT",f,"TOPLEFT",46,-13)
        local help=PCS.UIFont(f,"Wait for Recovery: Complete, then Select Text and Ctrl+C.",10.5)
        help:SetPoint("TOPLEFT",f,"TOPLEFT",16,-48);help:SetTextColor(C.muted[1],C.muted[2],C.muted[3])
        local close=PCS.UIButton(f,"Close",70,function() f:Hide() end);close:SetHeight(22);close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-12,-12)
        close:SetUIStyle("close")

        local codeWell=CreateFrame("Frame",nil,f)
        codeWell:SetPoint("TOPLEFT",f,"TOPLEFT",16,-68);codeWell:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-16,50)
        UI.Level(codeWell,f,1)
        codeWell.bg=UI.Fill(codeWell,"BACKGROUND",C.well);codeWell.bg:SetAllPoints()
        codeWell.outer=UI.Border(codeWell,C.black,1,"BORDER",0)
        codeWell.border=UI.Border(codeWell,C.border,1,"ARTWORK",1)
        codeWell:EnableMouse(true)

        local scroll=CreateFrame("ScrollFrame",nil,codeWell)
        scroll:SetPoint("TOPLEFT",codeWell,"TOPLEFT",6,-6);scroll:SetPoint("BOTTOMRIGHT",codeWell,"BOTTOMRIGHT",-18,6)
        UI.Level(scroll,codeWell,2)
        if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
        scroll:EnableMouse(true)

        local scrollRange=0
        local scrollbar=UI.ScrollBar(codeWell,"VERTICAL",8,320,function(_,value)
            if scroll.SetVerticalScroll then scroll:SetVerticalScroll(value) end
        end)
        scrollbar:SetPoint("TOPRIGHT",codeWell,"TOPRIGHT",-5,-6)
        scrollbar:SetPoint("BOTTOMRIGHT",codeWell,"BOTTOMRIGHT",-5,6)
        UI.Level(scrollbar,codeWell,4)

        local edit=CreateFrame("EditBox",nil,scroll);f.edit=edit
        UI.Level(edit,scroll,1)
        local font=PCS.Read(GameFontNormal and GameFontNormal.GetFont,GameFontNormal) or "Fonts\\FRIZQT__.TTF"
        edit:SetFont(font,11,"");edit:SetTextColor(C.text[1],C.text[2],C.text[3],1)
        edit:SetWidth(660);edit:SetHeight(320);edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:SetMaxLetters(0)

        local function PaintWell()
            codeWell.border:SetColor(edit.hasFocus and C.accentBright or C.border)
        end
        UI.OnTheme(PaintWell)

        local function SyncScroll()
            local viewH=PCS.Read(scroll.GetHeight,scroll) or 320
            local editH=PCS.Read(edit.GetHeight,edit) or 320
            scrollRange=math.max(0,editH-viewH)
            scrollbar:SetMinMaxValues(0,scrollRange)
            scrollbar:SetValue(math.min(scrollbar:GetValue(),scrollRange))
            scrollbar:UpdateThumb(viewH,editH)
            scrollbar:SetShown(scrollRange>1)
        end
        f.codeWell,f.scroll,f.scrollbar,f.SyncScroll=codeWell,scroll,scrollbar,SyncScroll

        local function Wheel(_,delta)
            scrollbar:SetValue(math.max(0,math.min(scrollRange,scrollbar:GetValue()-delta*45)))
        end
        for _,target in ipairs({codeWell,scroll,scrollbar}) do
            target:EnableMouseWheel(true);target:SetScript("OnMouseWheel",Wheel)
        end
        codeWell:SetScript("OnMouseDown",function() edit:SetFocus() end)
        scroll:SetScript("OnMouseDown",function() edit:SetFocus() end)
        edit:SetScript("OnEditFocusGained",function(self) self.hasFocus=true;PaintWell() end)
        edit:SetScript("OnEditFocusLost",function(self) self.hasFocus=false;PaintWell() end)
        edit:SetScript("OnEscapePressed",function() f:Hide() end)
        edit:SetScript("OnTextChanged",function() SyncScroll() end)
        scroll:SetScrollChild(edit)
        local selectText=PCS.UIButton(f,"Select Text",106,function() edit:SetFocus();edit:HighlightText() end)
        selectText:SetUIStyle("accent")
        selectText:SetHeight(22);selectText:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-14,12)
        f:SetScript("OnUpdate",function(self,dt)
            self.clock=(self.clock or 0)+dt
            if self.clock<.5 then return end
            self.clock=0
            local text=PCS.JourneyKillRecoveryText(LevelTrackerJourneyReplay)
            if self.text~=text then self.text=text;edit:SetText(text);edit:SetHeight(math.max(320,16*select(2,text:gsub("\n","\n"))+30));SyncScroll() end
        end)
        if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="LevelTrackerKillReport" end
    end
    f.text=PCS.JourneyKillRecoveryText(replay)
    f.edit:SetText(f.text);f.edit:SetHeight(math.max(320,16*select(2,f.text:gsub("\n","\n"))+30))
    if f.SyncScroll then f.SyncScroll() end
    f:Show();if f.Raise then f:Raise() end
end
