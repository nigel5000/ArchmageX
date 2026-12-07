local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local pending={}
local lastKnownGroup
local basic={hit=true,spellhit=true,crit=true,spellcrit=true,largest=true,smallest=true,damageDone=true}
local derived={combatDPS=true,damagePerCast=true,exchangeRatio=true,damagePerMana=true,unclassifiedDamage=true,
    killTimeEnemies=true,incomingEnemies=true,manaEnemies=true,deathEnemies=true}
local warning="Estimates of combined party/raid contributions against visible, eligible enemies. Your attacks and your allies' attacks contribute to the same party totals. These events do not identify the attacker and can include allies, pets or another player hitting the group's enemy. This is neither isolated personal data nor a complete group damage meter. Offscreen enemies and unreadable events can be absent."
local labels={combatDPS="Damage per Your Combat Second",damagePerCast="Damage per Your Cast",
    exchangeRatio="Damage / Your Damage Taken",damagePerMana="Damage per Your Mana Spent",
    incomingEnemies="Fights: Your Damage Taken By Enemy",manaEnemies="Fights: Your Mana Spent By Enemy Type",
    deathEnemies="Fights: Your Deaths By Enemy"}

function PCS.GroupState()
    local grouped,raid=PCS.Read(IsInGroup),PCS.Read(IsInRaid)
    if grouped==true or raid==true then lastKnownGroup=true;return true end
    if type(grouped)=="boolean" then lastKnownGroup=grouped;return grouped end
    local size=PCS.Read(GetNumGroupMembers)
    if PCS.Number(size) and size>=0 then lastKnownGroup=size>0;return lastKnownGroup end
end

function PCS.PartyTracking() return PCS.GroupState()==true and not PCS.db.paused end

function PCS.RegisterPartyRows(defs)
    PCS.partyRows={}
    local selected={}
    for _,def in ipairs(defs) do
        if basic[def.id] or derived[def.id] or def.provider=="outgoing" then
            selected[#selected+1]=def;PCS.partyRows[def.id]="party_"..def.id
        end
    end
    PCS.categories[#PCS.categories+1]={id="party",name="Party & Raid",icon="Ability_Warrior_BattleShout"}
    for _,source in ipairs(selected) do
        local name=(labels[source.id] or source.name).." (Group)"
        local def={id=PCS.partyRows[source.id],name=name,partySource=source.id,category="party",
            catalog=true,counter=true,icon=source.icon,iconPath=source.iconPath,labelWidth=205,provider="partyOutgoing",
            help=name..". "..warning.." Group includes parties and raids. Collection stops outside groups and during manual Pause. Party contributions are stored separately in live, cumulative, reset-history and character-level views."}
        if source.id=="hit" or source.id=="spellhit" then def.labelWidth=165 end
        if basic[source.id] then
            def.formula="party:"..source.id;def.format="number";def.partyBasic=true
            if source.id=="crit" or source.id=="spellcrit" then def.provider="partyCritical"
            elseif source.id=="hit" or source.id=="spellhit" then def.provider="partySchool" end
        else
            def.formula=source.formula:gsub("v%.","v.party."):gsub("core%.([%w]+)","v.party.%1"):gsub("tracked%.([%w]+)","v.party.%1")
            def.format=source.format
            if source.provider=="enemyFight" then
                def.formula=def.formula:gsub("map:mobs:","map:partyMobs:")
                def.provider="partyEnemy"
            end
            if source.id=="unclassifiedDamage" then def.formula="party:unclassifiedDamage" end
        end
        if source.depends then
            local list={}
            for id in source.depends:gmatch("[^,]+") do if PCS.partyRows[id] then list[#list+1]=PCS.partyRows[id] end end
            if #list>0 then def.depends=table.concat(list,",") end
        end
        defs[#defs+1]=def;PCS.catalogDefinitions[#PCS.catalogDefinitions+1]=def
        PCS.defaultOrder[#PCS.defaultOrder+1]=def.id;PCS.rowDefinitions[def.id]=def
    end
end

local function Value(data,key) return data.v["party."..key] or 0 end
function PCS.PartyRaw(source,data)
    if source=="largest" or source=="smallest" then return data.v["party."..source] end
    if source=="damageDone" then return Value(data,"damageDone") end
    if source=="unclassifiedDamage" then
        local total=Value(data,"schoolMixed")
        for _,mask in ipairs({1,2,4,8,16,32,64}) do total=total+Value(data,"school"..mask) end
        return math.max(0,Value(data,"damageDone")-total)
    end
    local kind=(source=="hit" or source=="crit") and "physical" or "magic"
    local attempts,landed,known,crits=Value(data,kind.."Attempts"),Value(data,kind.."Landed"),Value(data,kind.."Known"),Value(data,kind.."Crits")
    local critical=source=="crit" or source=="spellcrit"
    local denominator=critical and known or attempts
    local percent=denominator>0 and PCS.FormatNumber((critical and crits or landed)/denominator*100,1):gsub("%.0$","").."%" or "--"
    return percent.." / "..PCS.FormatNumber(critical and crits or landed)..(not critical and " / "..PCS.FormatNumber(attempts-landed) or "")
end

function PCS.PartyDetail(id,scope)
    local def=PCS.rowDefinitions[id]
    local data=(scope or PCS.db).catalog
    local stamp=data and (data.snap.partyStarted or data.started)
    local text=warning.." Party contributions begin "..(PCS.Number(stamp) and PCS.FormatTimestamp(stamp) or "with this record")..". Solo records and verified personal totals are separate. Native personal damage never replaces observed party contributions."
    if def.partySource=="combatDPS" then text=text.." Divides observed party/raid damage by your unpaused combat time. The time belongs to you; the damage combines observed party contributions."
    elseif def.partySource=="damagePerCast" then text=text.." Divides observed party/raid damage by your own successful casts. The cast count belongs to you; the damage combines observed party contributions."
    elseif def.partySource=="exchangeRatio" then text=text.." Compares observed party/raid damage done with damage received by you. Incoming damage is your personal damage taken; party members' incoming damage is not aggregated."
    elseif def.partySource=="damagePerMana" then text=text.." Divides observed party/raid damage by your own recorded mana spending. The mana cost belongs to you; the damage combines observed party contributions."
    elseif def.provider=="partyEnemy" then
        text=text.." Party kill times describe observed group fights. Damage taken, mana spending and deaths in the Fights rows marked (Group) belong to you; other members' incoming damage, mana and deaths are not aggregated. Requires a wholly grouped, unpaused fight with exactly one observed eligible enemy. Completion rows also require a confirmed group member's killing blow. Unseen enemies can still make this an estimate."
    elseif def.partySource=="hit" or def.partySource=="spellhit" or def.partySource=="crit" or def.partySource=="spellcrit" then
        text=text.." Hit rows show percent / landed / misses. Critical rows show percent / critical count. School classification uses the delivered event, never a guess from one player's cast timing."
    end
    return text
end

function PCS.PartyGap(reason,context)
    PCS.CatalogFlag("partyOutgoing",reason,context)
    PCS.CatalogFlag("partySchool",reason,context);PCS.CatalogFlag("partyCritical",reason,context)
end

function PCS.PartySkipped()
    local group=PCS.GroupState()
    if group==true and PCS.db.paused then PCS.PartyGap("Group combat feedback was skipped during manual Pause.")
    elseif group==nil and lastKnownGroup then PCS.PartyGap("Group membership was unreadable while enemy feedback arrived.") end
end

function PCS.QueuePartySample(entry)
    if #pending>=512 then PCS.PartyGap("The group observation queue overflowed.",entry.history);return end
    pending[#pending+1]=entry
end

function PCS.HasPendingPartySamples() return #pending>0 end

function PCS.PollPartySamples(force,eligible)
    if #pending==0 then return end
    local waiting={};local now=PCS.Read(GetTime)
    if not PCS.Number(now) then return end
    for _,entry in ipairs(pending) do
        if force or now-entry.at>=0.2 then
            if eligible(entry.record,entry,true) then
                local sample=entry.sample
                PCS.CatalogEach(function(data)
                    local function Add(key,amount) PCS.CatalogChange(data,"party."..key,amount) end
                    Add("attempts",1)
                    if sample.bucket then
                        Add(sample.bucket.."Attempts",1)
                        if sample.landed then Add(sample.bucket.."Landed",1) end
                        if sample.known and (sample.amount>0 or sample.amountRestricted) then
                            Add(sample.bucket.."Known",1)
                            if sample.crit then Add(sample.bucket.."Crits",1) end
                        end
                    else
                        Add("unclassified",1);data.flags.partySchool="Some group outcomes had no reliable damage-school classification."
                        if sample.amount>0 or sample.amountRestricted then data.flags.partyCritical="Some group critical outcomes had no reliable damage-school classification." end
                    end
                    if (sample.amount>0 or sample.amountRestricted) and not sample.known then data.flags.partyCritical="Some group critical-strike flags were unreadable." end
                    if sample.amount>0 then Add("damageDone",sample.amount) end
                end,entry.history)
                PCS.CatalogOutgoing(sample,entry.history,true,entry.at)
                PCS.FeedCommit(entry.at)
            elseif entry.allowed and entry.hostile and entry.partyEngaged then
                PCS.PartyGap("Some captured group outcomes lost readable target eligibility before they could settle.",entry.history)
            end
        else waiting[#waiting+1]=entry end
    end
    pending=waiting
end

function PCS.PartyCore(key,amount,context)
    if key~="spellsCast" and key~="damageTaken" and key~="manaSpent" then return end
    if not PCS.Number(amount) or amount==0 then return end
    local active=context and context.party
    if active==nil then active=PCS.PartyTracking() end
    if active then PCS.CatalogAdd("party."..key,amount,nil,context) end
end

function PCS.InitializeParty()
    for _,provider in ipairs({"partyOutgoing","partyEnemy","partySchool","partyCritical"}) do PCS.CatalogEnable(provider) end
    PCS.CatalogEach(function(data)
        if not data.snap.partyStarted then data.snap.partyStarted=PCS.CurrentTimestamp() end
    end)
end
