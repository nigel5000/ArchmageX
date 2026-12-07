local _, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("SettingsSync") or _AMX
local Bindings={};S.Bindings=Bindings
local modifiers={"AUTOLOOTTOGGLE","SELFCAST","FOCUSCAST","MOUSEOVERCAST","PICKUPACTION","SPLITSTACK","DRESSUP","CHATLINK","COMPAREITEMS","STICKYCAMERA"}
local modifierValues={NONE=true,SHIFT=true,CTRL=true,ALT=true,META=true}
local function NormalAction(action,index)
    if not S.Text(action) or action=="" or action:match("^HEADER") then return false end
    -- Direct bindings to a spell, item, macro, or frame can refer to objects
    -- that exist only on one character. Preserve those on the destination.
    if action:match("^SPELL ") or action:match("^ITEM ") or action:match("^MACRO ") or action:match("^CLICK ")then return false end
    local custom=S.Read(C_KeyBindings and C_KeyBindings.GetCustomBindingType,index)
    local context=S.Read(C_KeyBindings and C_KeyBindings.GetBindingContextForAction,action)
    return custom==nil and (context==nil or context==0)
end
local function SetID()
    local set=S.Read(GetCurrentBindingSet)
    if set==(ACCOUNT_BINDINGS or 1) or set==(CHARACTER_BINDINGS or 2)then return set end
end
local function KeyName(key)return S.Text(key) and #key>0 and #key<=96 and not key:find("[%c]")end
local function CanReadKey()
    return type(GetBindingAction)=="function" or (C_KeyBindings and type(C_KeyBindings.GetBindingByKey)=="function")
end
local function CurrentAction(key)
    local ok,action
    if type(GetBindingAction)=="function"then ok,action=pcall(GetBindingAction,key,false)
    elseif CanReadKey()then ok,action=pcall(C_KeyBindings.GetBindingByKey,key)
    else return end
    if not ok or not S.Public(action)then return end
    if action==nil or action=="" then return false end
    if S.Text(action)then return action end
end
function Bindings.Capture()
    local set,count=SetID(),S.Read(GetNumBindings)
    if not set or not S.Number(count) or count<1 or count>4096 or type(GetBinding)~="function"then
        return nil,0,"The current keybinding set is not available."
    end
    local snapshot={set=set,actions={},keys={},modifiers={}}
    for index=1,math.floor(count)do
        local row=S.Pack(pcall(GetBinding,index))
        if not row[1] then return nil,0,"A keybinding could not be read." end
        local action=row[2]
        if NormalAction(action,index)then
            snapshot.actions[action]=true
            local keys=type(GetBindingKey)=="function" and S.Pack(pcall(GetBindingKey,action)) or nil
            local first=keys and keys[1] and 2 or 4
            if first==4 then keys=row end
            for i=first,math.min(keys.n,130)do
                local key=keys[i]
                if KeyName(key)then snapshot.keys[key]=action end
            end
        end
    end
    if not next(snapshot.actions)then return nil,0,"No ordinary keybinding actions could be read."end
    for _,action in ipairs(modifiers)do
        local value=S.Read(GetModifiedClick,action)
        if S.Text(value) and modifierValues[value]then snapshot.modifiers[action]=value end
    end
    local captured=0
    for _ in pairs(snapshot.keys)do captured=captured+1 end
    for _ in pairs(snapshot.modifiers)do captured=captured+1 end
    return snapshot,captured
end
local function WriteKeys(values)
    local good=true
    for _,key in ipairs(S.Keys(values))do
        local value=values[key]
        local current=CurrentAction(key)
        if current~=value then
            local ok,result=pcall(SetBinding,key,value or nil)
            if not ok or not S.Public(result) or result==false or CurrentAction(key)~=value then good=false end
        end
    end
    return good
end
local function WriteModifiers(values)
    local good=true
    for _,action in ipairs(S.Keys(values))do
        local value=values[action]
        if S.Read(GetModifiedClick,action)~=value then
            local ok,result=pcall(SetModifiedClick,action,value)
            if not ok or not S.Public(result) or result==false or S.Read(GetModifiedClick,action)~=value then good=false end
        end
    end
    return good
end
local function Save(set)
    local ok,result=pcall(SaveBindings,set)
    return ok and S.Public(result) and result~=false and SetID()==set
end
function Bindings.Apply(snapshot,restore)
    if S.Combat()then return S.Result(0,0,nil,"Keybindings are waiting for combat to end.")end
    if type(SetBinding)~="function" or not CanReadKey() or type(SaveBindings)~="function"then
        return S.Result(0,0,nil,"This client does not expose keybinding changes.")
    end
    if not S.Table(snapshot) or not S.Table(snapshot.actions) or not S.Table(snapshot.keys) or not S.Table(snapshot.modifiers)then
        return S.Result(0,0,nil,"Invalid keybinding snapshot.")
    end
    local current,_,reason=Bindings.Capture()
    if not current then return S.Result(0,0,nil,reason)end
    if restore and (not S.Public(snapshot.set) or snapshot.set~=current.set)then
        return S.Result(0,0,nil,"Switch back to the binding set used before sync, then undo again.")
    end
    local eligible,wanted,preserve,onKey={},{},{},{}
    local skipped=0
    for action in pairs(current.actions)do
        if S.Public(snapshot.actions[action]) and snapshot.actions[action]==true then eligible[action]=true end
    end
    for key,action in pairs(snapshot.keys)do
        if KeyName(key) and S.Text(action) and eligible[action]then
            local existing=CurrentAction(key)
            onKey[key]=existing;wanted[key]=action
            if existing==nil or (existing and not eligible[existing])then preserve[action]=true end
        else skipped=skipped+1 end
    end
    -- Keep the destination's original keys for a command whose desired key
    -- belongs to a character-specific command. Propagate that protection to
    -- any other command trying to take one of those original keys.
    local again=true
    while again do
        again=false
        for key,action in pairs(wanted)do
            if not preserve[action] and preserve[onKey[key]]then preserve[action]=true;again=true end
        end
    end
    local plan={}
    for key,action in pairs(current.keys)do
        if eligible[action] and not preserve[action] then plan[key]=false end
    end
    for key,action in pairs(wanted)do
        if preserve[action] then skipped=skipped+1 else plan[key]=action end
    end
    local oldKeys,newKeys,clear={}, {},{}
    local changed=0
    for key,value in pairs(plan)do
        local old=CurrentAction(key)
        if old==nil then return S.Result(0,skipped,nil,"A destination key could not be verified. No bindings were changed.")end
        if old and (not eligible[old] or preserve[old]) then skipped=skipped+1
        elseif old~=value then
            oldKeys[key],newKeys[key],clear[key]=old,value,false;changed=changed+1
        end
    end
    local oldModifiers,newModifiers={},{}
    for _,action in ipairs(modifiers)do
        local value=snapshot.modifiers[action]
        if S.Public(value) and value~=nil then
            if S.Text(value) and modifierValues[value] and current.modifiers[action] and type(SetModifiedClick)=="function"then
                if current.modifiers[action]~=value then
                    oldModifiers[action],newModifiers[action]=current.modifiers[action],value;changed=changed+1
                end
            else skipped=skipped+1 end
        end
    end
    if changed==0 then return S.Result(0,skipped)end
    -- Clear only changed keys to make swaps deterministic. Save the existing
    -- account/character set, with rollback if any write or save fails.
    local ok=WriteKeys(clear) and WriteKeys(newKeys) and WriteModifiers(newModifiers)
    if ok then
        for key,value in pairs(newKeys)do if CurrentAction(key)~=value then ok=false;break end end
    end
    if ok and Save(current.set)then return S.Result(changed,skipped,current)end
    WriteKeys(clear)
    local keysRestored=WriteKeys(oldKeys)
    local modifiersRestored=WriteModifiers(oldModifiers)
    local saved=keysRestored and modifiersRestored and Save(current.set)
    if saved then return S.Result(0,skipped,nil,"Keybinding changes were rejected; the previous bindings were restored.")end
    return S.Result(0,skipped,current,"Keybinding changes were rejected and rollback could not be verified. Use Undo Last Apply to retry the backup.")
end
