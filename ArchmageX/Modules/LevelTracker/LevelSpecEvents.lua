local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local kind=PCS.levelMilestoneKind.specSwitch
-- The rows match the order of each class's Classic talent trees.
local trees={
    WARRIOR={{"Arms",12294,"Ability_Warrior_SavageBlow"},{"Fury",23881,"Spell_Nature_Bloodlust"},{"Protection",23922,"INV_Shield_05"}},
    PALADIN={{"Holy",635,"Spell_Holy_HolyBolt"},{"Protection",20925,"Spell_Holy_BlessingOfProtection"},{"Retribution",20375,"Ability_Warrior_InnerRage"}},
    HUNTER={{"Beast Mastery",19574,"Ability_Druid_FerociousBite"},{"Marksmanship",19434,"INV_Spear_07"},{"Survival",2973,"Ability_MeleeDamage"}},
    ROGUE={{"Assassination",2098,"Ability_Rogue_Eviscerate"},{"Combat",1752,"Spell_Shadow_RitualOfSacrifice"},{"Subtlety",16511,"Spell_Shadow_LifeDrain"}},
    PRIEST={{"Discipline",17,"Spell_Holy_PowerWordShield"},{"Holy",2061,"Spell_Holy_FlashHeal"},{"Shadow",15407,"Spell_Shadow_SiphonMana"}},
    SHAMAN={{"Elemental",403,"Spell_Nature_Lightning"},{"Enhancement",17364,"Ability_Shaman_Stormstrike"},{"Restoration",1064,"Spell_Nature_HealingWaveGreater"}},
    MAGE={{"Arcane",5143,"Spell_Nature_StarFall"},{"Fire",133,"Spell_Fire_FlameBolt"},{"Frost",116,"Spell_Frost_FrostBolt02"}},
    WARLOCK={{"Affliction",172,"Spell_Shadow_AbominationExplosion"},{"Demonology",697,"Spell_Shadow_SummonVoidWalker"},{"Destruction",348,"Spell_Fire_Immolation"}},
    DRUID={{"Balance",2912,"Spell_Arcane_StarFire"},{"Feral",5221,"Spell_Shadow_VampiricAura"},{"Restoration",5185,"Spell_Nature_HealingTouch"}},
}
local icons={}
for _,entries in pairs(trees) do
    for _,entry in ipairs(entries) do icons[entry[2]]="Interface\\Icons\\"..entry[3] end
end

local function Decode(payload)
    if not payload then return end
    local spell,label=payload:match("^(%d+):(.+)$")
    return tonumber(spell),label or payload
end

function PCS.SpecSwitchTitle(payload)
    local _,label=Decode(payload)
    return label and "Spec Switch: "..label or "Spec Switch"
end

function PCS.SpecSwitchTexture(payload)
    local spell=Decode(payload)
    if not spell or not icons[spell] then return end
    local texture=PCS.Read(C_Spell and C_Spell.GetSpellTexture,spell)
    return PCS.Number(texture) and texture>0 and texture or icons[spell]
end

local function Group(group)
    return PCS.Number(group) and (group==1 or group==2) and group or nil
end

local function ActiveGroup()
    return Group(PCS.Read(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup))
        or Group(PCS.Read(GetActiveTalentGroup))
end

local function Table(v) return PCS.Public(v) and type(v)=="table" end

local function TraitPoints(group)
    local spec=C_SpecializationInfo
    local config=PCS.Read(spec and spec.GetCombatConfigIDForSpecGroup,group)
    if not PCS.Number(config) or config<=0 then
        if ActiveGroup()~=group then return end
        config=PCS.Read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
        if not PCS.Number(config) or config<=0 then return end
    end
    local api=C_Traits
    local info=PCS.Read(api and api.GetConfigInfo,config)
    local id=Table(info) and Table(info.treeIDs) and info.treeIDs[1]
    if not PCS.Number(id) then return end
    local groups=PCS.Read(api.GetGroupDisplayInfoByTreeID,id)
    if not Table(groups) then return end
    local ordered={}
    for _,entry in ipairs(groups) do
        if Table(entry) and PCS.Number(entry.groupID) and PCS.Number(entry.orderIndex) then
            ordered[#ordered+1]=entry
        end
    end
    if #ordered~=3 then return end
    table.sort(ordered,function(a,b) return a.orderIndex==b.orderIndex and a.groupID<b.groupID or a.orderIndex<b.orderIndex end)
    local rows=PCS.Read(api.GetGroupCurrencyInfo,config,{ordered[1].groupID,ordered[2].groupID,ordered[3].groupID})
    if not Table(rows) or #rows==0 then return end
    local points,byID,names={0,0,0},{},{}
    for i,entry in ipairs(ordered) do byID[entry.groupID]=i;names[i]=PCS.LevelMilestoneName(entry.displayName) end
    for _,row in ipairs(rows) do
        if not Table(row) then return end
        local i=PCS.Number(row.traitNodeGroupID) and byID[row.traitNodeGroupID]
        if i then
            local currency=Table(row.currencyInfos) and row.currencyInfos[1]
            if not Table(currency) or not PCS.Number(currency.spent) or currency.spent<0 then return end
            points[i]=currency.spent
        end
    end
    return points,names
end

local function TalentPoints(group)
    local points,names=TraitPoints(group)
    if points then return points,names end
    if ActiveGroup()~=group then return end
    points,names={},{}
    for i=1,3 do
        local row=PCS.CatalogCall(GetTalentTabInfo,i)
        if not row or not PCS.Number(row[3]) or row[3]<0 then return end
        points[i],names[i]=row[3],PCS.LevelMilestoneName(row[1])
    end
    return points,names
end

local active,pending,recheckAt,lastNative,seeded
function PCS.SeedLevelSpecGroup()
    seeded=true
    if not active then active=ActiveGroup() end
end

local function Complete(now,force)
    local data=pending
    if not data or not force and now<data.nextRead then return end
    local points,names=TalentPoints(data.group)
    local index,highest,tied=nil,0,false
    for i,spent in ipairs(points or {}) do
        if spent>highest then index,highest,tied=i,spent,false
        elseif spent==highest and spent>0 then tied=true end
    end
    if highest==0 and not force and now<data.deadline then data.nextRead=now+.25;return end
    local entry=index and not tied and trees[data.class] and trees[data.class][index]
    local tree=tied and "Hybrid" or index and (names[index] or entry and entry[1])
    local spell=entry and entry[2]
    local slot=data.group==1 and (PCS.LevelMilestoneName(DUAL_SPEC_PRIMARY) or "Primary Spec")
        or (PCS.LevelMilestoneName(DUAL_SPEC_SECONDARY) or "Secondary Spec")
    local label=tree and (tree.." ("..slot..")") or slot
    local name=("%d:%s"):format(spell or 0,label)
    if not PCS.LevelMilestoneName(name) then name=("%d:%s"):format(spell or 0,data.group==1 and "Primary Spec" or "Secondary Spec") end
    if PCS.RecordLevelMilestone(kind,name,data.stamp) and data.stamp.event then
        PCS.ArchiveGameEvent("spec_switch",data.stamp.event,nil,data.previous,data.group,data.class,tree,spell,
            points and points[1],points and points[2],points and points[3])
    end
    pending=nil
end

local function Confirm(group,previous,capture,now)
    if not group or group==active then return end
    previous=previous or active
    active=group
    if not previous or previous==group then return end
    local stamp=capture()
    if not stamp then return end
    Complete(now,true)
    local class=PCS.CatalogCall(UnitClass,"player")
    pending={group=group,previous=previous,class=class and PCS.LevelMilestoneName(class[2]),stamp=stamp,
        nextRead=now,deadline=now+2}
    Complete(now)
end

function PCS.LevelSpecGroupChanged(current,previous,capture)
    if not seeded then return end
    local now=GetTime()
    local group=Group(current) or ActiveGroup()
    if not group then return end
    recheckAt,lastNative=nil,now
    Confirm(group,Group(previous),capture,now)
end

function PCS.CheckLevelSpecGroupSoon()
    if not seeded then return end
    local now=GetTime()
    if not active then active=ActiveGroup()
    elseif not lastNative or now-lastNative>=1 then recheckAt=recheckAt or now+.25 end
end

function PCS.PollLevelSpecSwitch(capture,force)
    if not recheckAt and not pending then return end
    local now=GetTime()
    if recheckAt and (force or now>=recheckAt) then
        local group=ActiveGroup()
        recheckAt=nil
        Confirm(group,active,capture,now)
    end
    Complete(now,force)
end
