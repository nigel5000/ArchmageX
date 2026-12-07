local ADDON, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("SettingsSync") or _AMX
local groups={{key="game",label="WoW settings",adapter=S.Game},
    {key="bindings",label="keybindings",adapter=S.Bindings},
    {key="suite",label="ArchmageX preferences",adapter=S.Suite}}
local LEGACY_SCOPE, LEGACY_HUB = "nu" .. "ri", "Nu" .. "riMod"
local function MigrateSuiteValues(bucket)
    if S.Table(bucket) and S.Table(bucket.values) and bucket.values[LEGACY_HUB]~=nil and bucket.values.ArchmageX==nil then
        bucket.values.ArchmageX=bucket.values[LEGACY_HUB]
        bucket.values[LEGACY_HUB]=nil
    end
end
local function MigrateLegacyKeys(db)
    if S.Table(db.scopes) and db.scopes[LEGACY_SCOPE]~=nil and db.scopes.suite==nil then
        db.scopes.suite=db.scopes[LEGACY_SCOPE];db.scopes[LEGACY_SCOPE]=nil
    end
    if S.Table(db.profile) then
        if S.Table(db.profile.data) and db.profile.data[LEGACY_SCOPE]~=nil and db.profile.data.suite==nil then
            db.profile.data.suite=db.profile.data[LEGACY_SCOPE];db.profile.data[LEGACY_SCOPE]=nil
        end
        if S.Table(db.profile.data) then MigrateSuiteValues(db.profile.data.suite) end
        if S.Table(db.profile.counts) and db.profile.counts[LEGACY_SCOPE]~=nil and db.profile.counts.suite==nil then
            db.profile.counts.suite=db.profile.counts[LEGACY_SCOPE];db.profile.counts[LEGACY_SCOPE]=nil
        end
    end
    if S.Table(db.characters) then
        for _,state in pairs(db.characters) do
            if S.Table(state) then
                if S.Table(state.applied) and state.applied[LEGACY_SCOPE]~=nil and state.applied.suite==nil then
                    state.applied.suite=state.applied[LEGACY_SCOPE];state.applied[LEGACY_SCOPE]=nil
                end
                if S.Table(state.backup) and state.backup[LEGACY_SCOPE]~=nil and state.backup.suite==nil then
                    state.backup.suite=state.backup[LEGACY_SCOPE];state.backup[LEGACY_SCOPE]=nil
                end
                if S.Table(state.backup) then MigrateSuiteValues(state.backup.suite) end
            end
        end
    end
end
local function Load()
    if not S.Table(SettingsSyncDB)then SettingsSyncDB={}end
    local db=SettingsSyncDB
    S.db=db
    MigrateLegacyKeys(db)
    if not S.Public(db.auto) or type(db.auto)~="boolean"then db.auto=false end
    if not S.Table(db.scopes)then db.scopes={}end
    for _,group in ipairs(groups)do
        local key=group.key
        if not S.Public(db.scopes[key]) or type(db.scopes[key])~="boolean"then db.scopes[key]=key=="suite" end
    end
    if not S.Table(db.characters)then db.characters={}end
    if not S.Number(db.revision) or db.revision<0 or db.revision~=math.floor(db.revision)then db.revision=0 end
end
local function Profile()
    local profile=S.db and S.db.profile
    if S.Table(profile) and S.Table(profile.data) and S.Number(profile.revision)then return profile end
end
local function State(key,create)
    if not S.db or not key then return end
    local state=S.db.characters[key]
    if not S.Table(state)then
        if not create then return end
        state={};S.db.characters[key]=state
    end
    if not S.Table(state.applied)then state.applied={}end
    return state
end
function S.SetAuto(value)
    if S.db then S.db.auto=value==true end
end
function S.SetScope(key,value)
    if S.db and (key=="suite" or key=="game" or key=="bindings")then S.db.scopes[key]=value==true end
end
function S.GetSkip()
    local key=S.Character()
    local state=State(key)
    return state and S.Public(state.skip) and state.skip==true or false
end
function S.SetSkip(value)
    local key=S.Character()
    if not key then S.Say("Your character is not ready yet.");return end
    State(key,true).skip=value==true
end
local function Counts(profile)
    local parts={}
    for _,group in ipairs(groups)do
        local count=S.Table(profile.counts) and profile.counts[group.key]
        if S.Number(count)then parts[#parts+1]=count.." "..group.label end
    end
    return table.concat(parts,", ")
end
function S.Status()
    if not S.db then return end
    local profile=Profile()
    if not profile then S.Say("No shared profile yet. Save Current Setup on your configured character.")
    else
        local source=S.Text(profile.sourceName) and profile.sourceName or "your source character"
        S.Say("Profile "..profile.revision.." from "..source..": "..Counts(profile)..".")
    end
    local key=S.Character()
    local state=State(key)
    local selected={}
    for _,group in ipairs(groups)do if S.db.scopes[group.key]then selected[#selected+1]=group.label end end
    S.Say("Auto-apply "..(S.db.auto and "on" or "off")..". Selected: "..(#selected>0 and table.concat(selected,", ") or "none").."."
        ..(S.GetSkip() and " This character is excluded from auto-apply." or "")
        ..(state and S.Table(state.backup) and next(state.backup) and " Undo is available here." or ""))
end
function S.Capture()
    if not S.db then return end
    if S.Combat()then S.Say("Save your setup out of combat.");return end
    local key,label=S.Character()
    if not key then S.Say("Your character is not ready yet.");return end
    local profile={source=key,sourceName=label,counts={},data={}}
    for _,group in ipairs(groups)do
        local ok,data,count=pcall(group.adapter.Capture)
        if ok and S.Table(data)then profile.data[group.key]=data;profile.counts[group.key]=count
        else S.Say("Could not capture "..group.label.." on this client.")end
    end
    if not next(profile.data)then S.Say("Nothing was saved. Your previous profile is still available.");return end
    S.db.revision=S.db.revision+1
    profile.revision=S.db.revision
    S.db.profile=profile
    S.Say("Saved setup from "..label..": "..Counts(profile)..". Choose what to apply on your other characters.")
end
function S.Apply(mode)
    if not S.db or S.applying then return end
    local auto,restore=mode=="auto",mode=="undo"
    if auto and not S.db.auto then return end
    if S.Combat()then
        if not S.pending or not auto then S.pending=mode or "manual" end
        if not auto then S.Say("Queued until combat ends.")end
        return
    end
    local key,label,guid=S.Character()
    local profile=Profile()
    if auto and not profile then return end
    -- A name alone cannot distinguish a new alt from an existing GUID-keyed
    -- source or excluded character. Let the next identity event retry.
    if auto and not guid and key and not State(key) then
        if S.Text(profile.source) and profile.source:match("^Player%-") then key=nil end
        for existing in pairs(S.db.characters) do
            if S.Text(existing) and existing:match("^Player%-") then key=nil;break end
        end
    end
    if not key then
        if auto then S.waitingForIdentity=true else S.Say("Your character is not ready yet.") end
        return
    end
    if auto then S.waitingForIdentity=nil end
    local state=State(key)
    if auto and (profile.source==key or (guid and profile.source==guid) or profile.sourceName==label or (state and state.skip==true))then return end
    local data
    if restore then
        data=state and state.backup
        if not S.Table(data) or not next(data)then S.Say("No previous setup to restore on this character.");return end
        state.skip=true
    else
        if not profile then S.Say("Save a profile before applying it.");return end
        data=profile.data
    end
    state=state or State(key,true)
    S.applying=true
    local details,newBackup={},{}
    local needsReload,any=false,false
    for _,group in ipairs(groups)do
        local id=group.key
        if (restore or S.db.scopes[id]) and (not auto or state.applied[id]~=profile.revision)then
            local snapshot=data[id]
            if S.Table(snapshot)then
                any=true
                local ok,result=pcall(group.adapter.Apply,snapshot,restore)
                if not ok or not S.Table(result)then result=S.Result(0,0,nil,"That category could not be applied.")end
                if result.error then S.Say(group.label..": "..result.error)
                else
                    if not restore then state.applied[id]=profile.revision end
                    details[#details+1]=group.label..": "..result.changed.." changed"..(result.skipped>0 and (", "..result.skipped.." skipped") or "")
                end
                if restore then
                    if result.error or result.skipped>0 then newBackup[id]=snapshot end
                elseif S.Table(result.backup)then newBackup[id]=result.backup end
                if id=="suite" and result.changed>0 then needsReload=true end
            elseif not restore and not auto then details[#details+1]="No saved "..group.label end
        end
    end
    if restore then state.backup=next(newBackup) and newBackup or nil;state.applied={}
    elseif next(newBackup)then state.backup=newBackup end
    S.applying=false
    if any or not auto then
        if #details>0 then S.Say((restore and "Undo: " or "Profile: ")..table.concat(details,"; ")..".")
        elseif not any then S.Say("No selected categories are available to apply.")end
        if restore then S.Say("Auto-apply is paused on this character. Clear Skip This Character to resume it.")end
    end
    if needsReload then S.Say("Type /reload when ready to load the updated addon preferences.")end
end
function S.ApplyNow()S.Apply("manual")end
function S.Undo()S.Apply("undo")end
local function Command(text)
    if not S.db then return end
    local cmd,value=(text or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd=="" and ArchmageX and ArchmageX:IsManaging("SettingsSync")then ArchmageX:Open("SettingsSync","settings")
    elseif cmd=="save" then S.Capture()
    elseif cmd=="apply" then S.ApplyNow()
    elseif cmd=="undo" then S.Undo()
    elseif cmd=="status" then S.Status()
    elseif (value=="on" or value=="off") and cmd=="auto" then S.SetAuto(value=="on");S.Status()
    elseif (value=="on" or value=="off") and cmd=="skip" then S.SetSkip(value=="on");S.Status()
    elseif (value=="on" or value=="off") and (cmd=="suite" or cmd=="game" or cmd=="bindings")then S.SetScope(cmd,value=="on");S.Status()
    else
        S.Say("/amxss save | apply | undo | status | auto on/off | skip on/off | suite/game/bindings on/off")
    end
end
SLASH_SETTINGSSYNC1="/amxss"
SLASH_SETTINGSSYNC2="/ssync"
SlashCmdList.SETTINGSSYNC=Command
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterUnitEvent("UNIT_NAME_UPDATE","player")
local entered=false
local function OnLogin(attempt)
    if not S.db or not S.db.auto or not Profile()then return end
    local cvarsReady=S.Read(C_CVar and C_CVar.AreCVarsLoaded)
    if attempt<4 and not S.Combat() and (not S.Character() or cvarsReady==false) and C_Timer and type(C_Timer.After)=="function"then
        C_Timer.After(.75,function()OnLogin(attempt+1)end);return
    end
    S.Apply("auto")
end
events:SetScript("OnEvent",function(_,event,name)
    if event=="ADDON_LOADED" and name==ADDON then Load()
    elseif event=="PLAYER_LOGIN" then S.Character()
    elseif event=="PLAYER_ENTERING_WORLD" and not entered then
        S.Character()
        entered=true
        if C_Timer and type(C_Timer.After)=="function"then C_Timer.After(.75,function()OnLogin(1)end)else OnLogin(1)end
    elseif event=="UNIT_NAME_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
        if S.waitingForIdentity then S.Apply("auto") end
    elseif event=="PLAYER_REGEN_ENABLED" then
        local pending=S.pending;S.pending=nil
        if pending then S.Apply(pending)
        elseif S.waitingForIdentity then S.Apply("auto")end
    end
end)
