local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local eventLimit=128
PCS.levelMilestoneRevision=0
PCS.levelMilestoneFilterRevision=0
PCS.levelFirstMinor=8
PCS.levelMilestoneTypes={
    {key="death",label="Personal Death",short="Death",color={.94,.89,.86}},
    {key="levelUp",label="Level Up",short="Level",color={1,.76,.30}},
    {key="rare",label="Rare Mob Kill",short="Rare",color={.82,.90,.98}},
    {key="dungeon",label="Dungeon Boss Kill",short="Boss",color={.43,.74,1}},
    {key="raid",label="Raid Boss Kill",short="Raid",color={.80,.58,1}},
    {key="pvp",label="PvP Kill",short="PvP",color={1,.46,.49},defaultOff=true,icon="Interface\\Icons\\INV_BannerPVP_01"},
    {key="flight",label="Flight Taken",short="Flight",color={1,.90,.56}},
    {key="killXP",label="Regular Mob Kill XP",color={.90,.64,.52},xp=true},
    {key="explorationXP",label="Area Discovery",color={.46,.80,.86},xp=true},
    {key="questXP",label="Quest XP",color={.91,.78,.47},xp=true},
    {key="otherXP",label="Other XP",color={.73,.77,.81},xp=true},
    {key="worldBoss",label="World Boss Kill",short="World",color={1,.68,.36},newIcon=0},
    {key="setFullyUnlocked",label="Set Fully Unlocked",short="Set",color={1,.86,.46},newIcon=1},
    {key="enteredInstance",label="Entered Instance",short="Entered",color={.49,.91,.87},newIcon=2},
    {key="exitedInstance",label="Exited Instance",short="Exited",color={1,.72,.52},newIcon=3},
    {key="flightEnded",label="Flight Ended",short="Landed",color={1,.90,.56},newIcon=4},
    {key="hearthstone",label="Hearthstone",short="Hearth",color={.57,.86,1},icon="Interface\\Icons\\INV_Misc_Rune_01"},
    {key="mageTravel",label="Mage Teleports & Portals",short="Mage Travel",color={.75,.69,1},icon="Interface\\Icons\\Spell_Arcane_PortalStormWind"},
    {key="login",label="Login",short="Login",color={.32,.86,.98},icon="Interface\\Icons\\INV_Misc_PocketWatch_01"},
    {key="vendorSales",label="Vendor Sales",short="Sale",color={.97,.82,.39},icon="Interface\\Icons\\INV_Misc_Coin_01",defaultMinor=true},
    {key="repairs",label="Repairs",short="Repair",color={.97,.59,.46},icon="Interface\\Icons\\Trade_BlackSmithing",defaultMinor=true},
    {key="specSwitch",label="Spec Switch",short="Spec",color={.71,.79,1},icon="Interface\\Icons\\Spell_Arcane_Arcane01",defaultMinor=true},
}
-- Numeric IDs are part of the saved history and layer order. Append new
-- types and place them in the display order without renumbering old ones.
PCS.levelMilestoneKind={rare=3,dungeon=4,raid=5,pvp=6,flight=7,worldBoss=12,setFullyUnlocked=13,enteredInstance=14,exitedInstance=15,flightEnded=16,hearthstone=17,mageTravel=18,login=19,vendorSales=20,repairs=21,specSwitch=22}
local kinds=PCS.levelMilestoneKind
local namedKinds={3,4,5,6,7,kinds.worldBoss,kinds.setFullyUnlocked,kinds.enteredInstance,kinds.exitedInstance,kinds.flightEnded,kinds.hearthstone,kinds.mageTravel,kinds.login,kinds.vendorSales,kinds.repairs,kinds.specSwitch}
local defaultOrder={1,kinds.worldBoss,3,4,5,kinds.setFullyUnlocked,kinds.enteredInstance,kinds.exitedInstance,6,7,kinds.flightEnded,kinds.hearthstone,kinds.mageTravel,kinds.login,kinds.vendorSales,kinds.repairs,kinds.specSwitch,8,9,10,11,2}
local insertAfter={[kinds.worldBoss]=1,[kinds.setFullyUnlocked]=kinds.raid,
    [kinds.enteredInstance]=kinds.setFullyUnlocked,[kinds.exitedInstance]=kinds.enteredInstance,[kinds.flightEnded]=kinds.flight,
    [kinds.hearthstone]=kinds.flightEnded,[kinds.mageTravel]=kinds.hearthstone,[kinds.login]=kinds.mageTravel,
    [kinds.vendorSales]=kinds.login,[kinds.repairs]=kinds.vendorSales,[kinds.specSwitch]=kinds.repairs}

PCS.journeyPopupOptions={{kinds.vendorSales,"journeyVendorSales"},{kinds.repairs,"journeyRepairs"},{kinds.specSwitch,"journeySpecSwitches"}}

-- IDs 23 onward are persisted. Append new entries; use the display order to move them.
PCS.tradeSkillKinds={}
local previous=kinds.specSwitch
for _,entry in ipairs({
    {"mining","Mining",186,"Trade_Mining",.77,.70,.56},
    {"herbalism","Herbalism",182,"Spell_Nature_NatureTouchGrow",.54,.83,.45},
    {"skinning","Skinning",393,"INV_Misc_Pelt_Wolf_01",.86,.68,.50},
    {"fishing","Fishing",356,"Trade_Fishing",.48,.77,.95},
    {"alchemy","Alchemy",171,"Trade_Alchemy",.68,.89,.53},
    {"blacksmithing","Blacksmithing",164,"Trade_BlackSmithing",.82,.74,.65},
    {"enchanting","Enchanting",333,"Trade_Engraving",.75,.60,.96},
    {"engineering","Engineering",202,"Trade_Engineering",.97,.77,.43},
    {"leatherworking","Leatherworking",165,"Trade_LeatherWorking",.82,.62,.47},
    {"tailoring","Tailoring",197,"Trade_Tailoring",.72,.67,.96},
    {"cooking","Cooking",185,"INV_Misc_Food_15",.97,.70,.45},
    {"firstAid","First Aid",129,"Spell_Holy_SealOfSacrifice",.84,.89,.76},
    {"weaponSkill","Weapon Skills",false,"Ability_MeleeDamage",.80,.82,.85},
    {"classSkill","Class Skills",false,"INV_Misc_Book_09",.66,.80,1},
}) do
    local key,label,line,icon,r,g,b=unpack(entry)
    local id=#PCS.levelMilestoneTypes+1
    PCS.levelMilestoneTypes[id]={key=key,label=label,short=label,color={r,g,b},icon="Interface\\Icons\\"..icon,skillEvent=true}
    kinds[key]=id
    if line then PCS.tradeSkillKinds[line]=id end
    namedKinds[#namedKinds+1]=id
    defaultOrder[#defaultOrder+1]=id
    insertAfter[id]=previous
    previous=id
end
local noXPID=#PCS.levelMilestoneTypes+1
PCS.levelMilestoneTypes[noXPID]={
    key="killNoXP",
    label="Regular Mob Kill (No XP)",
    short="Kill",
    color={.76,.62,.54},
    defaultMinor=true,
    noXPKill=true,
    xpIcon=0,
}
kinds.killNoXP=noXPID
namedKinds[#namedKinds+1]=noXPID
defaultOrder[#defaultOrder+1]=noXPID
insertAfter[noXPID]=PCS.levelFirstMinor

local mountedID=#PCS.levelMilestoneTypes+1
PCS.levelMilestoneTypes[mountedID]={
    key="mounted",
    label="Mounted",
    short="Mount",
    color={199/255,164/255,123/255},
    icon="Interface\\Icons\\Ability_Mount_RidingHorse",
    defaultMinor=true,
}
kinds.mounted=mountedID
namedKinds[#namedKinds+1]=mountedID
defaultOrder[#defaultOrder+1]=mountedID
insertAfter[mountedID]=kinds.flightEnded

local dismountedID=#PCS.levelMilestoneTypes+1
PCS.levelMilestoneTypes[dismountedID]={
    key="dismounted",
    label="Dismounted",
    short="Dismount",
    color={166/255,138/255,108/255},
    icon="Interface\\Icons\\INV_Boots_05",
    defaultMinor=true,
}
kinds.dismounted=dismountedID
namedKinds[#namedKinds+1]=dismountedID
defaultOrder[#defaultOrder+1]=dismountedID
insertAfter[dismountedID]=mountedID

local classTrainerID=#PCS.levelMilestoneTypes+1
PCS.levelMilestoneTypes[classTrainerID]={
    key="classTrainer",
    label="Class Trainer",
    short="Trained",
    color={.64,.56,1},
    icon="Interface\\Icons\\INV_Misc_Book_11",
    trainerEvent=true,
}
kinds.classTrainer=classTrainerID
namedKinds[#namedKinds+1]=classTrainerID
defaultOrder[#defaultOrder+1]=classTrainerID
insertAfter[classTrainerID]=kinds.specSwitch

local function SkillDetail(payload)
    if not payload then return end
    local tag,id,icon,title=payload:match("^(%a+):(%d+):(%d+):%d+:(.+)$")
    if not title then return end
    return tag,tonumber(id),tonumber(icon),title
end

function PCS.TradeItemTexture(id)
    local api=C_Item or {}
    local texture=PCS.Read(api.GetItemIconByID or GetItemIcon,id)
    if PCS.Number(texture) and texture>0 then return texture end
    local info=PCS.CatalogCall(api.GetItemInfoInstant or GetItemInfoInstant,id)
    if info and PCS.Number(info[5]) and info[5]>0 then return info[5] end
end

function PCS.SkillMilestoneIcon(kind,payload)
    local tag,id,icon=SkillDetail(payload)
    if icon and icon>0 then return icon end
    if tag=="loot" or tag=="craft" then
        local texture=PCS.TradeItemTexture(id)
        if texture then return texture end
    end
    return PCS.levelMilestoneTypes[kind].icon
end

function PCS.FormatCopper(copper)
    if not PCS.Number(copper) or copper<=0 then return end
    copper=math.floor(copper+.5)
    local gold=math.floor(copper/10000)
    local silver=math.floor(copper/100)%100
    local coins=copper%100
    return gold>0 and (PCS.FormatNumber(gold).."g "..silver.."s "..coins.."c")
        or silver>0 and (silver.."s "..coins.."c") or coins.."c"
end

local function ValidSpellTexture(value)
    if PCS.Number(value) and value>0 and value==math.floor(value) and value~=134400 then
        return value
    end
    if PCS.Public(value) and type(value)=="string" and value~="" and not value:find("[|:%c]") and not value:match("^%d+$") then
        if not value:lower():find("inv_misc_questionmark",1,true) then return value end
    end
end
PCS.ValidSpellTexture=ValidSpellTexture

local spellBookCache,requestedSpellLoads=nil,{}

function PCS.InvalidateSpellBookCache()
    spellBookCache=nil
end

local function BuildSpellBookCache()
    if spellBookCache then return spellBookCache end
    local cache={byID={},byFull={},byName={}}
    local function Store(id,name,sub,icon)
        if not (PCS.Public(name) and type(name)=="string" and name~="") then return end
        local sid=PCS.Number(id) and id>0 and id==math.floor(id) and id or 0
        local tex=ValidSpellTexture(icon)
        local subStr=PCS.Public(sub) and type(sub)=="string" and sub or ""
        local entry={id=sid,name=name,subtext=subStr,icon=tex}
        if sid>0 and (not cache.byID[sid] or (tex and not cache.byID[sid].icon)) then
            cache.byID[sid]=entry
        end
        local nk=name:lower()
        if subStr~="" then
            local fk=nk.."\0"..subStr:lower()
            if not cache.byFull[fk] or (tex and not cache.byFull[fk].icon) then
                cache.byFull[fk]=entry
            end
        end
        local prev=cache.byName[nk]
        if not prev or (tex and not prev.icon) or (tex and prev.icon and sid>prev.id) then
            cache.byName[nk]=entry
        end
    end
    local book=C_SpellBook
    if book and type(book.GetNumSpellBookSkillLines)=="function" and
        type(book.GetSpellBookSkillLineInfo)=="function" and
        type(book.GetSpellBookItemInfo)=="function" then
        local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local spellKind=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
        local lines=PCS.Read(book.GetNumSpellBookSkillLines)
        if PCS.Number(lines) and lines>0 and lines<=1000 then
            for tab=1,lines do
                local info=PCS.Read(book.GetSpellBookSkillLineInfo,tab)
                if PCS.Public(info) and type(info)=="table" and not info.offSpecID and not info.isGuild and
                    PCS.Number(info.itemIndexOffset) and PCS.Number(info.numSpellBookItems) and
                    info.itemIndexOffset>=0 and info.numSpellBookItems>=0 and info.numSpellBookItems<=10000 then
                    for slot=info.itemIndexOffset+1,info.itemIndexOffset+info.numSpellBookItems do
                        local item=PCS.Read(book.GetSpellBookItemInfo,slot,bank)
                        if PCS.Public(item) and type(item)=="table" and PCS.Public(item.itemType) and
                            item.itemType==spellKind and not item.isOffSpec then
                            local id=PCS.Number(item.spellID) and item.spellID>0 and item.spellID
                                or (PCS.Number(item.actionID) and item.actionID>0 and item.actionID) or 0
                            local name=PCS.Public(item.name) and type(item.name)=="string" and item.name or nil
                            local sub=PCS.Public(item.subName) and type(item.subName)=="string" and item.subName or nil
                            local icon=ValidSpellTexture(item.iconID)
                            if id>0 and (not name or not icon) then
                                local sinfo=C_Spell and type(C_Spell.GetSpellInfo)=="function" and PCS.Read(C_Spell.GetSpellInfo,id)
                                if PCS.Public(sinfo) and type(sinfo)=="table" then
                                    name=name or (PCS.Public(sinfo.name) and type(sinfo.name)=="string" and sinfo.name or nil)
                                    icon=icon or ValidSpellTexture(sinfo.iconID) or ValidSpellTexture(sinfo.originalIconID)
                                elseif type(GetSpellInfo)=="function" then
                                    local legacy=PCS.CatalogCall(GetSpellInfo,id)
                                    if legacy then
                                        name=name or (PCS.Public(legacy[1]) and type(legacy[1])=="string" and legacy[1] or nil)
                                        icon=icon or ValidSpellTexture(legacy[3])
                                    end
                                end
                                if not icon then
                                    icon=ValidSpellTexture(PCS.Read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,id))
                                end
                            end
                            if id>0 and (not sub or sub=="") then
                                local st=PCS.Read(C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext,id)
                                if PCS.Public(st) and type(st)=="string" and st~="" then sub=st end
                            end
                            Store(id,name,sub,icon)
                        end
                    end
                end
            end
        end
    elseif type(GetNumSpellTabs)=="function" and type(GetSpellTabInfo)=="function" and type(GetSpellBookItemInfo)=="function" then
        local bank=BOOKTYPE_SPELL or "spell"
        local lines=PCS.Read(GetNumSpellTabs)
        if PCS.Number(lines) and lines>0 and lines<=1000 then
            for tab=1,lines do
                local tinfo=PCS.CatalogCall(GetSpellTabInfo,tab)
                local offset=tinfo and PCS.Number(tinfo[3]) and tinfo[3]
                local count=tinfo and PCS.Number(tinfo[4]) and tinfo[4]
                if offset and count and offset>=0 and count>=0 and count<=10000 then
                    for slot=offset+1,offset+count do
                        local sinfo=PCS.CatalogCall(GetSpellBookItemInfo,slot,bank)
                        if sinfo and PCS.Public(sinfo[1]) and sinfo[1]=="SPELL" then
                            local id=PCS.Number(sinfo[2]) and sinfo[2]>0 and sinfo[2] or 0
                            local ninfo=type(GetSpellBookItemName)=="function" and PCS.CatalogCall(GetSpellBookItemName,slot,bank) or nil
                            local name=ninfo and PCS.Public(ninfo[1]) and type(ninfo[1])=="string" and ninfo[1] or nil
                            local sub=ninfo and PCS.Public(ninfo[2]) and type(ninfo[2])=="string" and ninfo[2] or nil
                            local icon=type(GetSpellBookItemTexture)=="function" and ValidSpellTexture(PCS.Read(GetSpellBookItemTexture,slot,bank)) or nil
                            Store(id,name,sub,icon)
                        end
                    end
                end
            end
        end
    end
    spellBookCache=cache
    return cache
end

function PCS.LookupSpellBookSpell(baseName,subtext,spellID)
    local cache=BuildSpellBookCache()
    if PCS.Number(spellID) and spellID>0 and cache.byID[spellID] then
        return cache.byID[spellID]
    end
    if PCS.Public(baseName) and type(baseName)=="string" and baseName~="" then
        local nk=baseName:lower()
        if PCS.Public(subtext) and type(subtext)=="string" and subtext~="" then
            local exact=cache.byFull[nk.."\0"..subtext:lower()]
            if exact then return exact end
        end
        if cache.byName[nk] then return cache.byName[nk] end
    end
end

function PCS.ClassTrainerDetail(payload)
    if not (PCS.Public(payload) and type(payload)=="string") then return end
    local tag,spellID,iconStr,copper,title=payload:match("^(%a+):(%d+):([^:]*):(%d+):(.*)$")
    if not tag or (tag~="spell" and tag~="train") then return end
    local icon
    local iconNum=tonumber(iconStr)
    if iconNum then
        icon=iconNum>0 and iconNum or nil
    elseif iconStr~="" then
        icon=iconStr
    end
    return tag,tonumber(spellID),icon,tonumber(copper),title
end

local function LookupSpellTexture(query)
    if not query then return end
    local tex=ValidSpellTexture(PCS.Read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,query))
    if tex then return tex end
    if C_Spell and type(C_Spell.GetSpellInfo)=="function" then
        local info=PCS.Read(C_Spell.GetSpellInfo,query)
        if PCS.Public(info) and type(info)=="table" then
            tex=ValidSpellTexture(info.iconID) or ValidSpellTexture(info.originalIconID)
            if tex then return tex end
        end
    end
    if type(GetSpellInfo)=="function" then
        local legacy=PCS.CatalogCall(GetSpellInfo,query)
        if legacy then
            tex=ValidSpellTexture(legacy[3])
            if tex then return tex end
        end
    end
end

function PCS.ClassTrainerIcon(payload)
    local _,spellID,icon,_,title=PCS.ClassTrainerDetail(payload)
    local direct=ValidSpellTexture(icon)
    if direct then return direct end
    if spellID and spellID>0 then
        local tex=LookupSpellTexture(spellID)
        if tex then return tex end
        local sb=PCS.LookupSpellBookSpell(nil,nil,spellID)
        if sb and sb.icon then return sb.icon end
        if not requestedSpellLoads[spellID] and C_Spell and type(C_Spell.RequestLoadSpellData)=="function" then
            requestedSpellLoads[spellID]=true
            pcall(C_Spell.RequestLoadSpellData,spellID)
        end
    end
    if PCS.Public(title) and type(title)=="string" and title~="" then
        local baseName,subtext=title:match("^(.-)%s*%(([^%(%)]+)%)$")
        if not baseName or baseName=="" then baseName,subtext=title,nil end
        local sb=PCS.LookupSpellBookSpell(baseName,subtext,spellID)
        if sb and sb.icon then return sb.icon end
        local tex=LookupSpellTexture(baseName)
        if tex then return tex end
    end
    return PCS.levelMilestoneTypes[kinds.classTrainer].icon
end

function PCS.ClassTrainerTitle(payload)
    local tag,_,_,copper,title=PCS.ClassTrainerDetail(payload)
    local cost=copper and copper>0 and PCS.FormatCopper(copper) or nil
    if title and title~="" then
        return cost and ("Trained: "..title.." (-"..cost..")") or ("Trained: "..title)
    end
    if cost then return "Class Trainer (-"..cost..")" end
    if PCS.Public(payload) and type(payload)=="string" and payload~="" and not tag then
        return "Trained: "..payload
    end
    return "Class Trainer"
end

function PCS.SetLevelMilestoneTexture(icon,kind,name)
    local def=PCS.levelMilestoneTypes[kind]
    local texture=def.skillEvent and PCS.SkillMilestoneIcon(kind,name)
        or def.trainerEvent and PCS.ClassTrainerIcon(name)
        or kind==kinds.specSwitch and PCS.SpecSwitchTexture(name)
        or def.icon
    if not texture then return false end
    icon:SetTexture(texture)
    icon:SetTexCoord(0,1,0,1)
    icon:SetVertexColor(1,1,1)
    return true
end

function PCS.LevelMilestoneTitle(kind,name)
    local def=PCS.levelMilestoneTypes[kind]
    if def.skillEvent then
        local _,_,_,title=SkillDetail(name)
        return title or def.label
    end
    if def.trainerEvent then return PCS.ClassTrainerTitle(name) end
    if kind==kinds.specSwitch then return PCS.SpecSwitchTitle(name) end
    if kind==kinds.mageTravel then return name or def.label end
    if kind==kinds.hearthstone then return name and name~="" and name~="Hearthstone" and "Hearthstone: "..name or "Hearthstone" end
    if kind==kinds.mounted or kind==kinds.dismounted then
        local label=def.label
        return name and name~="" and (label..": "..name) or label
    end
end

local function Table(v) return PCS.Public(v) and type(v)=="table" end
local function Seconds(v) return PCS.Number(v) and v>=0 end

function PCS.InitializeLevelMilestoneFilters()
    local db=PCS.db
    local saved=Table(db.levelMilestoneVisibility) and db.levelMilestoneVisibility or nil
    local savedPopout=Table(db.levelMilestonePopoutVisibility) and db.levelMilestonePopoutVisibility or {}
    local savedMajor=Table(db.levelMilestoneMajor) and db.levelMilestoneMajor or {}
    local savedOrder=Table(db.levelMilestoneOrder) and db.levelMilestoneOrder or {}
    local clean,popout,major,order,seen={},{},{},{},{}
    for kind,def in ipairs(PCS.levelMilestoneTypes) do
        local v=saved and saved[def.key]
        if PCS.Public(v) and type(v)=="boolean" then clean[def.key]=v
        else clean[def.key]=not def.defaultOff and (saved~=nil or not def.xp or db.levelXPMarkers~=false) end
        v=savedPopout[def.key]
        if PCS.Public(v) and type(v)=="boolean" then popout[def.key]=v
        else popout[def.key]=kind~=2 and clean[def.key] end
        v=savedMajor[def.key]
        if PCS.Public(v) and type(v)=="boolean" then major[def.key]=v
        else major[def.key]=not (def.xp or def.defaultMinor) end
    end
    for i=1,#defaultOrder do
        local kind=savedOrder[i]
        if PCS.Number(kind) and PCS.levelMilestoneTypes[kind] and not seen[kind] then
            order[#order+1]=kind;seen[kind]=true
        end
    end
    for _,kind in ipairs(defaultOrder) do
        if not seen[kind] and not insertAfter[kind] then order[#order+1]=kind end
    end
    for _,kind in ipairs(defaultOrder) do
        local after=insertAfter[kind]
        if after and not seen[kind] then
            for i,value in ipairs(order) do
                if value==after then table.insert(order,i+1,kind);break end
            end
        end
    end
    db.levelMilestoneVisibility,db.levelMilestonePopoutVisibility=clean,popout
    db.levelMilestoneMajor,db.levelMilestoneOrder=major,order
    PCS.levelMilestoneFilterRevision=PCS.levelMilestoneFilterRevision+1
end

local function Visibility(popout)
    local key=popout and "levelMilestonePopoutVisibility" or "levelMilestoneVisibility"
    if not Table(PCS.db[key]) then PCS.InitializeLevelMilestoneFilters() end
    return PCS.db[key]
end

function PCS.LevelMilestoneVisible(kind,popout)
    local def=PCS.levelMilestoneTypes[kind]
    return def and Visibility(popout)[def.key]==true or false
end

function PCS.SetLevelMilestoneVisible(kind,visible,popout)
    local def=PCS.levelMilestoneTypes[kind]
    if not def or PCS.LevelMilestoneVisible(kind,popout)==visible then return end
    Visibility(popout)[def.key]=visible
    PCS.levelMilestoneFilterRevision=PCS.levelMilestoneFilterRevision+1
end

function PCS.LevelMilestoneMajor(kind)
    return PCS.db.levelMilestoneMajor[PCS.levelMilestoneTypes[kind].key]==true
end

function PCS.SetLevelMilestoneMajor(kind,major)
    local def=PCS.levelMilestoneTypes[kind]
    if not def or PCS.LevelMilestoneMajor(kind)==major then return end
    PCS.db.levelMilestoneMajor[def.key]=major
    PCS.levelMilestoneFilterRevision=PCS.levelMilestoneFilterRevision+1
end

function PCS.MoveLevelMilestone(kind,delta)
    local order=PCS.db.levelMilestoneOrder
    for i,value in ipairs(order) do
        if value==kind then
            local nextIndex=i+delta
            if order[nextIndex] then
                order[i],order[nextIndex]=order[nextIndex],value
                PCS.levelMilestoneFilterRevision=PCS.levelMilestoneFilterRevision+1
            end
            return
        end
    end
end

function PCS.LevelMilestoneName(v)
    if not PCS.Public(v) or type(v)~="string" or #v>160 then return end
    local name=v:gsub("[|%c]",""):match("^%s*(.-)%s*$")
    if name~="" then return name end
end

-- The cap record is a lifetime log; regular leveling charts keep their
-- existing per-level budget. The visible window never controls retention.
local function Limit(record,kind)
    if PCS.levelMilestoneTypes[kind] and PCS.levelMilestoneTypes[kind].skillEvent then return nil end
    if kind==kinds.vendorSales or kind==kinds.repairs or kind==kinds.specSwitch or kind==kinds.killNoXP or kind==kinds.mounted or kind==kinds.dismounted or kind==kinds.classTrainer then return nil end
    return record.level~=PCS.levelTripCap and kind~=kinds.flight and kind~=kinds.flightEnded and kind~=kinds.login and eventLimit or nil
end

local function CleanSavedName(raw,cache)
    if not cache then return PCS.LevelMilestoneName(raw) end
    if not PCS.Public(raw) or type(raw)~="string" or #raw>160 then return end
    local name=cache.names[raw]
    if name~=nil then return name or nil end
    name=PCS.LevelMilestoneName(raw)
    -- Repeated boss names are common. Bound this temporary reload cache
    -- even when every PvP opponent has a different name.
    if cache.size<512 then cache.names[raw]=name or false;cache.size=cache.size+1 end
    return name
end

local function MilestoneName(kind,raw,cache)
    if kind==kinds.flight then
        return PCS.Public(raw) and (raw=="Measured" or raw=="Legacy") and raw or ""
    end
    if kind==kinds.flightEnded then return PCS.Public(raw) and raw=="Estimated" and "Estimated" or "" end
    if kind==kinds.mounted or kind==kinds.dismounted then return CleanSavedName(raw,cache) or "" end
    return CleanSavedName(raw,cache)
end

local function CleanLog(saved,elapsed,stride,kind,limit,cache,locations,portraits)
    if not Table(saved) then return end
    local length,used,last=#saved,0,-1
    local cleanPortraits={}
    local first=limit and math.max(1,stride*(math.floor(length/stride)-limit)+1) or 1
    for i=first,length-stride+1,stride do
        local at,progress=saved[i],saved[i+1]
        if Seconds(at) and at>=last and at<=elapsed and PCS.Number(progress) and
            (progress==-1 or progress>=0 and progress<=1) then
            local name=stride==3 and MilestoneName(kind,saved[i+2],cache)
            if stride==2 or name then
                if used+1~=i then saved[used+1],saved[used+2]=at,progress end
                if stride==3 then saved[used+3]=name end
                if locations then
                    local raw=locations[i]
                    local location=CleanSavedName(raw,cache)
                    if used+1~=i or not PCS.Public(raw) or location~=raw then locations[used+1]=location end
                end
                local display=portraits and PCS.ValidKillPortrait(portraits[i])
                if display then cleanPortraits[used+1]=display end
                used,last=used+stride,at
            end
        end
    end
    for i=length,used+1,-1 do saved[i]=nil end
    if used>0 then return saved,next(cleanPortraits) and cleanPortraits or nil end
end

function PCS.CleanLevelMilestones(record)
    if not Seconds(record.levelUpAt) or record.levelUpAt>record.elapsed then record.levelUpAt=nil end
    local limit=Limit(record)
    local locations=Table(record.levelDeathLocations) and record.levelDeathLocations or nil
    record.levelDeaths=CleanLog(record.levelDeaths,record.elapsed,2,nil,limit,locations and {names={},size=0},locations)
    if record.levelDeaths and locations then
        for index in pairs(locations) do
            if not PCS.Number(index) or index<1 or index>=#record.levelDeaths or index%2~=1 then locations[index]=nil end
        end
        record.levelDeathLocations=next(locations) and locations or nil
    else record.levelDeathLocations=nil end
    local saved=record.levelEvents
    if not Table(saved) then record.levelEvents=nil;record.levelEventPortraits=nil;return end
    local clean,cleanPortraits={},{}
    local portraits=Table(record.levelEventPortraits) and record.levelEventPortraits
    for _,kind in ipairs(namedKinds) do
        local bound=Limit(record,kind)
        local cache=not bound and kind~=kinds.flight and kind~=kinds.flightEnded and kind~=kinds.mounted and kind~=kinds.dismounted and {names={},size=0} or nil
        local sidecar=portraits and Table(portraits[kind]) and portraits[kind] or nil
        clean[kind],cleanPortraits[kind]=CleanLog(saved[kind],record.elapsed,3,kind,bound,cache,nil,sidecar)
    end
    record.levelEvents=next(clean) and clean or nil
    record.levelEventPortraits=next(cleanPortraits) and cleanPortraits or nil
end

local function XPPosition(level)
    if level>=PCS.levelTripCap then return -1 end
    local xp,maximum=PCS.LevelProgressXP(level)
    if not Seconds(xp) or not Seconds(maximum) or maximum<=0 or xp>maximum then
        local trip=PCS.history.levelProgress
        local last=trip and trip.level==level and trip.points[#trip.points]
        xp,maximum=last and last[2],last and trip.maximum
    end
    return Seconds(xp) and Seconds(maximum) and maximum>0 and xp<=maximum and xp/maximum or -1
end

local function Append(log,stride,at,progress,name,limit,locations)
    if limit and #log>=stride*limit then
        for i=1,#log-stride do log[i]=log[i+stride] end
        if locations then
            for i=1,#log-stride,stride do locations[i]=locations[i+stride] end
            locations[#log-stride+1]=nil
        end
        for i=1,stride do log[#log]=nil end
    end
    local index=#log+1
    log[#log+1]=at;log[#log+1]=progress
    if stride==3 then log[#log+1]=name end
    PCS.levelMilestoneRevision=PCS.levelMilestoneRevision+1
    return index
end

function PCS.LevelMilestoneStamp(record)
    if record and record.level<=PCS.levelTripCap and Seconds(record.elapsed) then
        return {record=record,at=record.elapsed,progress=XPPosition(record.level),event=PCS.CaptureEventHistoryPoint()}
    end
end

function PCS.RecordLevelMilestone(kind,name,stamp,portrait)
    local def=PCS.levelMilestoneTypes[kind]
    if not PCS.history or not def or kind<3 or def.xp then return end
    name=MilestoneName(kind,kind==kinds.flight and "Measured" or name)
    if not name then return end
    if not stamp then
        local context=PCS.HistoryContext()
        local level=context and context.level
        stamp=level and PCS.LevelMilestoneStamp(PCS.history.levels[level])
    end
    if not stamp then return end
    local record=stamp.record
    if not record.levelEvents then record.levelEvents={} end
    local log=record.levelEvents[kind]
    if not log then log={};record.levelEvents[kind]=log end
    portrait=PCS.ValidKillPortrait(portrait)
    if kind~=kinds.rare and kind~=kinds.dungeon and kind~=kinds.raid and kind~=kinds.worldBoss and kind~=kinds.killNoXP then portrait=nil end
    if portrait and not record.levelEventPortraits then record.levelEventPortraits={} end
    local portraits=record.levelEventPortraits
    if portrait and not portraits[kind] then portraits[kind]={} end
    local sidecar=portraits and portraits[kind]
    local index=Append(log,3,stamp.at,stamp.progress,name,Limit(record,kind),sidecar)
    if portrait then sidecar[index]=portrait end
    if stamp.event then
        local detail=kind==kinds.specSwitch and PCS.SpecSwitchTitle(name)
            or kind==kinds.classTrainer and PCS.ClassTrainerTitle(name)
            or name
        if portrait then PCS.ArchiveGameEvent("milestone",stamp.event,nil,def.key,detail,stamp.progress,portrait)
        else PCS.ArchiveGameEvent("milestone",stamp.event,nil,def.key,detail,stamp.progress) end
    end
    return true
end

function PCS.RecordMerchantMilestone(source,copper)
    local kind=source=="moneyVendorSales" and kinds.vendorSales or source=="moneyRepairs" and kinds.repairs
    if not kind or not PCS.Number(copper) or copper<=0 or copper~=math.floor(copper) then return end
    local amount=PCS.FormatCopper(copper)
    if amount then PCS.RecordLevelMilestone(kind,(kind==kinds.repairs and "-" or "+")..amount) end
end

local function Boundary(log,stride,at,afterEqual,offset,first,stop)
    local low=first and (first-1)/stride or 0
    local high=stop and (stop-1)/stride or math.floor(#log/stride)
    while low<high do
        local mid=math.floor((low+high)/2)
        local value=log[1+mid*stride]
        if offset then value=value+offset;if value<0 then value=0 end end
        if value<at or afterEqual and value==at then low=mid+1 else high=mid end
    end
    return 1+low*stride
end

local archivedTrainerMergedCache={}
local function ArchivedClassTrainerMergedLog(record)
    local live=record and record.levelEvents and record.levelEvents[kinds.classTrainer] or nil
    local archivedByLevel=PCS.JourneyArchivedTraining and PCS.JourneyArchivedTraining() or nil
    local archived=record and record.level and archivedByLevel and archivedByLevel[record.level] or nil
    if not archived or #archived==0 or not Seconds(record.elapsed) then return live end
    local liveLen=live and #live or 0
    local key=record.level
    local cached=archivedTrainerMergedCache[key]
    if cached and cached.archivedRef==archived and cached.archivedCount==#archived and
        cached.liveRef==live and cached.liveCount==liveLen and
        (cached.elapsed==record.elapsed or (not cached.hasClamped and record.elapsed>=cached.elapsed and record.elapsed+.5<cached.nextAt)) then
        return cached.merged
    end
    local liveItems,items={},{}
    if live then
        for i=1,liveLen-2,3 do
            local item={at=live[i],progress=live[i+1],payload=live[i+2],used=false,seq=#items+1}
            liveItems[#liveItems+1]=item
            items[#items+1]=item
        end
    end
    local trip=record.level<PCS.levelTripCap and Table(record.levelProgress) and
        Seconds(record.levelProgress.maximum) and record.levelProgress.maximum>0 and
        Table(record.levelProgress.points) and record.levelProgress or nil
    local function EstimateProgress(at)
        if not trip then return -1 end
        local pts=trip.points
        local lo,hi=0,#pts
        while lo<hi do
            local mid=math.floor((lo+hi+1)/2)
            if pts[mid][1]<=at then lo=mid else hi=mid-1 end
        end
        if lo>0 then return math.max(0,math.min(1,pts[lo][2]/trip.maximum)) end
        return -1
    end
    local hasClamped,nextAt=false,math.huge
    for _,entry in ipairs(archived) do
        if entry.at<=record.elapsed+.5 then
            if entry.at>record.elapsed then hasClamped=true end
            local at=math.min(entry.at,record.elapsed)
            local best,bestD
            for idx,item in ipairs(liveItems) do
                if not item.used then
                    local d=math.abs(item.at-at)
                    if d<=2.5 and (not bestD or d<bestD) then best,bestD=idx,d end
                end
            end
            if best then
                liveItems[best].used=true
            else
                items[#items+1]={at=at,progress=EstimateProgress(at),payload="train:0:0:"..entry.copper..":",seq=#items+1}
            end
        elseif entry.at<nextAt then
            nextAt=entry.at
        end
    end
    table.sort(items,function(a,b) return a.at==b.at and a.seq<b.seq or a.at<b.at end)
    local merged={}
    for _,item in ipairs(items) do
        merged[#merged+1]=item.at
        merged[#merged+1]=item.progress
        merged[#merged+1]=item.payload
    end
    archivedTrainerMergedCache[key]={archivedRef=archived,archivedCount=#archived,liveRef=live,liveCount=liveLen,
        elapsed=record.elapsed,hasClamped=hasClamped,nextAt=nextAt,merged=#merged>0 and merged or nil}
    return #merged>0 and merged or nil
end

local function VisitRecordedRanges(record,visible,visit,first,last,includeLast,offset)
    if not record then return end
    local function Range(log,stride,kind,locations)
        if not log or not visible[kind] then return end
        local start=first and Boundary(log,stride,first,false,offset) or 1
        local stop=last and Boundary(log,stride,last,includeLast~=false,offset)-stride or #log-stride+1
        if start<=stop then visit(kind,log,stride,start,stop,locations) end
    end
    Range(record.levelDeaths,2,1,record.levelDeathLocations)
    if record.levelEvents then
        for _,kind in ipairs(namedKinds) do
            if kind~=kinds.classTrainer then Range(record.levelEvents[kind],3,kind) end
        end
    end
    if visible[kinds.classTrainer] then
        Range(ArchivedClassTrainerMergedLog(record),3,kinds.classTrainer)
    end
end

local function VisitRecorded(record,visible,visit,first,last)
    VisitRecordedRanges(record,visible,function(kind,log,stride,start,stop,locations)
        for i=start,stop,stride do
            local portraits=record.levelEventPortraits and record.levelEventPortraits[kind]
            visit(log[i],log[i+1],kind,stride==3 and log[i+2] or locations and locations[i],portraits and portraits[i])
        end
    end,first,last)
end
PCS.VisitLevelRecordedMilestones=VisitRecorded

function PCS.VisitCapMilestoneRanges(record,visible,offset,first,last,includeLast,visit)
    if last<0 or last==0 and not includeLast then return end
    -- Compare in the same time coordinate used to place icons so adjacent
    -- slices partition cleanly even after a fractional played-time offset.
    VisitRecordedRanges(record,visible,visit,first,last,includeLast,offset)
end

function PCS.SplitCapMilestoneRange(log,stride,offset,first,last,origin,width,bins,visit)
    local stop=last+stride
    for slot=1,bins do
        if first>=stop then return end
        local nextIndex=slot==bins and stop or Boundary(log,stride,origin+slot*width,false,offset,first,stop)
        if nextIndex>first then
            visit(slot,first,nextIndex-stride)
            first=nextIndex
        end
    end
end

local function DeathLocation()
    local inside=PCS.Read(IsInInstance)==true
    if type(GetInstanceInfo)=="function" then
        local ok,name,mode=pcall(GetInstanceInfo)
        if ok then
            local hasMode=PCS.Public(mode) and type(mode)=="string" and mode~=""
            if hasMode and mode~="none" or not hasMode and inside then
                inside=true
                local location=PCS.LevelMilestoneName(name)
                if location then return location end
            end
        end
    end
    if inside then
        local instance=PCS.LevelMilestoneName(PCS.Read(GetRealZoneText))
        if instance then return instance end
    end

    local zone
    if C_Map then
        local id=PCS.Read(C_Map.GetBestMapForUnit,"player")
        for _=1,8 do
            if not PCS.Number(id) or id<=0 then break end
            local map=PCS.Read(C_Map.GetMapInfo,id)
            if not Table(map) then break end
            local name=PCS.LevelMilestoneName(map.name)
            -- Classic capital maps can lack the newer IsCityMap flag.
            local flags=map.flags
            if name and (id>=1453 and id<=1458 or PCS.Number(flags) and math.floor(flags/0x100000)%2==1) then return name end
            if not zone and PCS.Number(map.mapType) and map.mapType==3 then zone=name end
            local parent=map.parentMapID
            if not PCS.Number(parent) or parent==id then break end
            id=parent
        end
    end
    return zone or PCS.LevelMilestoneName(PCS.Read(GetRealZoneText)) or PCS.LevelMilestoneName(PCS.Read(GetZoneText))
end

function PCS.RecordLevelDeath(context)
    local history=PCS.history
    local level=context and context.level
    local record=level and history and history.levels[level]
    if not record or level>PCS.levelTripCap or not Seconds(record.elapsed) then return end
    local log=record.levelDeaths
    if not log then log={};record.levelDeaths=log end
    -- Keep the old time/progress pairs. Only deaths with a readable location
    -- need an entry, keyed by their position in that same log.
    local location,locations=DeathLocation(),record.levelDeathLocations
    if location and not locations then locations={};record.levelDeathLocations=locations end
    local index=Append(log,2,record.elapsed,XPPosition(level),nil,Limit(record),locations)
    if locations then locations[index]=location end
    PCS.ArchiveGameEvent("death",nil,nil,location)
end

function PCS.RecordLevelUp(record)
    if record.level>=PCS.levelTripCap or not Seconds(record.elapsed) or record.levelUpAt~=nil then return end
    record.levelUpAt=record.elapsed
    PCS.levelMilestoneRevision=PCS.levelMilestoneRevision+1
    PCS.ArchiveGameEvent("level_up",nil,nil,record.level+1)
end

local function FinishedAt(record)
    if not record then return end
    if Seconds(record.levelUpAt) then return record.levelUpAt end
    local progress=record.levelProgress
    if Table(progress) and PCS.Public(progress.finished) and progress.finished==true and Seconds(record.elapsed) then
        return record.elapsed
    end
end

function PCS.LevelMilestoneTimeAtLevel(record,at)
    return Seconds(record.played) and Seconds(record.elapsed) and math.max(0,at+record.played-record.elapsed) or at
end
local TimeAtLevel=PCS.LevelMilestoneTimeAtLevel

function PCS.ProjectLevelJourneySegment(segment,at)
    local first,start,last,ending,_,offset=unpack(segment,1,6)
    local duration=ending-start
    local fraction=duration>0 and math.max(0,math.min(1,(offset+at-start)/duration)) or 0
    return first+(last-first)*fraction,start+duration*fraction
end

function PCS.LevelJourneyMarkerPosition(model,record,level,at,progress)
    local segment=model.journeySegments and model.journeySegments[level]
    if segment and segment[6] then
        -- Identical played-time interpolation to the line and activity colors.
        local x,time=PCS.ProjectLevelJourneySegment(segment,at)
        return x,time/model.limit
    elseif Seconds(progress) then
        -- Older levels can have an XP log without played-time anchors.
        return level+progress,PCS.LevelMilestoneHeight(model,level,TimeAtLevel(record,at),progress)
    end
end

function PCS.LevelMilestoneHeight(model,level,played,progress)
    if model.mode=="endgame" then return model.trackHeight
    elseif model.mode=="current" then
        if Seconds(progress) and progress<=1 then return progress end
    else
        local start=model.milestones[level]
        if Seconds(start) and Seconds(played) and model.limit>0 then
            local ending=model.milestones[level+1] or (model.level==level and model.live and model.live.time)
            local time=start+played
            return math.min(time,ending or time,model.limit)/model.limit
        end
    end
end

function PCS.LastLevelMilestoneAt(record)
    if not Table(record) then return end
    local deaths=record.levelDeaths
    local last=deaths and deaths[#deaths-1]
    if record.levelEvents then
        for _,log in pairs(record.levelEvents) do
            local at=log[#log-2]
            if Seconds(at) and (not last or at>last) then last=at end
        end
    end
    if last then return TimeAtLevel(record,last) end
end

function PCS.VisitLevelMilestones(model,offset,visible,emit,first,last)
    local levels,cap=PCS.history.levels,PCS.levelTripCap
    local level=model.level
    if model.mode=="endgame" then
        if not model.preview and model.finish and visible[2] then emit(0,2,cap,0,nil,model.trackHeight) end
        VisitRecorded(levels[level],visible,function(at,_,kind,name)
            local played=math.max(0,at+offset)
            if played<=model.atLevel+.011 then emit(0,kind,level,played,name,model.trackHeight) end
        end,first and first>0 and first-offset-.011 or nil,last and last-offset+.011)
    elseif model.mode=="current" then
        VisitRecorded(levels[level],visible,function(at,progress,kind,name)
            local played=math.max(0,at+offset)
            if played<=model.xLimit+.011 then
                emit(math.min(1,played/model.xLimit),kind,level,played,name,PCS.LevelMilestoneHeight(model,level,played,progress))
            end
        end,first and first>0 and first-offset-.011 or nil,last and last-offset+.011)
    else
        for i=1,math.min(level,cap) do
            local start=model.milestones[i]
            if i>1 and visible[2] then
                if not start and model.milestones[i-1] then
                    local previous=levels[i-1]
                    local finish=FinishedAt(previous)
                    if finish then start=model.milestones[i-1]+TimeAtLevel(previous,finish) end
                end
                if start then emit((i-1)/(cap-1),2,i,start,nil,math.min(1,start/model.limit)) end
            end
            local record=levels[i]
            if i<cap and record then
                VisitRecorded(record,visible,function(at,progress,kind,name)
                    local x,height=PCS.LevelJourneyMarkerPosition(model,record,i,at,progress)
                    if x then emit((x-1)/(cap-1),kind,i,TimeAtLevel(record,at),name,height) end
                end)
            end
        end
    end
end
