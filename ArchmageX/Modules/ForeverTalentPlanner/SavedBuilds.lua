local _, _AMX = ...; local P = _AMX and _AMX.Module and _AMX.Module("ForeverTalentPlanner") or _AMX
local function Copy(values)
    local result={}
    if P.Table(values) then
        for id,value in pairs(values) do
            if P.Number(id) and id>0 and P.Number(value) and value>0 then result[id]=math.floor(value) end
        end
    end
    return result
end
local function Same(a,b)
    a=Copy(a);b=Copy(b)
    for id,n in pairs(a) do if b[id]~=n then return false end end
    for id,n in pairs(b) do if a[id]~=n then return false end end
    return true
end
local function Name(value)
    if not P.String(value) then return nil,"Enter a build name." end
    value=value:gsub("[%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
    if value=="" then return nil,"Enter a build name." end
    if #value>192 then return nil,"That build name is too long." end
    return value
end
local function GameBuild()
    local version,build,_,interface=P.Read(GetBuildInfo)
    if P.Number(build) then build=string.format("%.0f",build) end
    return {build=P.String(build) and build or "Unknown",version=P.String(version) and version or "Unknown",
        interface=P.Number(interface) and interface or nil}
end
local function Now()
    local value=P.Read(GetServerTime)
    if not P.Number(value) then value=P.Read(time) end
    return P.Number(value) and value or 0
end
function P.GetSavedBuild(id)
    if not P.db or not P.Number(id) then return end
    local r=P.db.savedBuilds[id]
    if P.Table(r) and P.String(r.name) and P.Table(r.ranks) and P.String(r.classFile) then return r end
end
function P.SavedBuildList()
    local result={};if not P.db then return result end
    local class=P.PlayerClass()
    for id in pairs(P.db.savedBuilds) do
        local record=P.GetSavedBuild(id)
        if record and record.classFile==class then result[#result+1]={id=id,record=record} end
    end
    table.sort(result,function(a,b) return a.id>b.id end)
    return result
end
function P.BuildTotals()
    local totals,names={0,0,0},{}
    if P.build then
        for i=1,3 do
            local id=P.tree.groupOrder[i]
            if id then totals[i]=P.build:Spent(nil,id);names[i]=P.tree.groups[id].name end
        end
    end
    return totals,names
end
function P.SplitText(record)
    local values={}
    for i=1,3 do
        local n=P.Table(record.totals) and record.totals[i] or 0
        values[i]=tostring(P.Number(n) and math.max(0,math.floor(n)) or 0)
    end
    return table.concat(values,"/")
end
function P.CreationBuildText(record)
    local n=record.createdGameBuild
    return "Created Build "..(P.String(n) and P.Literal(n) or "Unknown")
end
function P.DefaultBuildName()
    local totals,names=P.BuildTotals()
    local index=P.DominantTree(totals)
    return index>0 and names[index].." "..P.SplitText({totals=totals}) or "Build "..P.db.nextBuildID
end
local function Snapshot(record)
    local meta=GameBuild()
    record.ranks=Copy(P.build.ranks);record.choices=Copy(P.build.choices)
    record.signature=P.tree.signature;record.treeID=P.tree.id;record.classFile=P.PlayerClass()
    record.totals,record.treeNames=P.BuildTotals()
    record.maximum=P.db.maxLevel;record.level=P.build.level;record.budget=P.build.budget
    record.updatedAt=Now();record.lastSavedGameBuild=meta.build;record.lastSavedGameVersion=meta.version
    return meta
end
function P.SaveNamedBuild(name)
    if not P.build then return nil,"Load your talent tree before saving a build." end
    local cleaned,reason=Name(name);if not cleaned then return nil,reason end
    local id=P.db.nextBuildID;P.db.nextBuildID=id+1
    local record={id=id,name=cleaned};local meta=Snapshot(record)
    record.createdAt=record.updatedAt;record.createdGameBuild=meta.build
    record.createdGameVersion=meta.version;record.createdInterface=meta.interface
    P.db.savedBuilds[id]=record;P.selectedSaveID=id
    return id
end
function P.UpdateSavedBuild(id)
    local record=P.GetSavedBuild(id)
    if not record then return false,"Select a saved build first." end
    if not P.build or record.classFile~=P.PlayerClass() then return false,"Load your class talent tree first." end
    Snapshot(record) -- Original creation timestamp and game build stay intact.
    return true
end
function P.RenameSavedBuild(id,name)
    local record=P.GetSavedBuild(id)
    if not record then return false,"Select a saved build first." end
    local cleaned,reason=Name(name);if not cleaned then return false,reason end
    record.name=cleaned;return true
end
function P.DeleteSavedBuild(id)
    if not P.GetSavedBuild(id) then return false,"Select a saved build first." end
    P.db.savedBuilds[id]=nil
    if P.selectedSaveID==id then P.selectedSaveID=nil end
    return true
end
function P.SavedBuildIsDirty(record)
    return P.build and (P.Bool(record.maximum)~=P.db.maxLevel or not Same(record.ranks,P.build.ranks) or
        not Same(record.choices,P.build.choices)) or false
end
function P.LoadNamedBuild(id)
    local record=P.GetSavedBuild(id)
    if not record then return false,"Saved build not found." end
    if record.classFile~=P.PlayerClass() then return false,"This build belongs to another class." end
    local tree,reason=P.ReadTree();if not tree then return false,reason end
    local total=0;for _,rank in pairs(Copy(record.ranks)) do total=total+rank end
    local maximum=P.Bool(record.maximum) or total>P.Budget(tree,false)
    P.db.maxLevel=maximum;P.tree=tree;P.build=P.NewBuild(tree,maximum)
    P.build:Restore({ranks=record.ranks,choices=record.choices});P.build:Save()
    P.selectedSaveID=id
    local adjusted=not P.String(record.signature) or record.signature~=tree.signature or
        not Same(record.ranks,P.build.ranks) or not Same(record.choices,P.build.choices)
    if adjusted then return true,"Loaded compatible talents. Review this older build against the current tree." end
    return true,maximum and not P.Bool(record.maximum) and
        "Loaded in Max Level mode to keep all planned points." or "Saved build loaded."
end
