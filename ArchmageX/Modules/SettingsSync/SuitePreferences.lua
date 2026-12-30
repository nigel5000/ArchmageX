local _, _AMX = ...; local S = _AMX and _AMX.Module and _AMX.Module("SettingsSync") or _AMX
local Suite={};S.Suite=Suite
-- Explicit preference paths. Never copy a whole addon DB. This keeps recorded
-- inventory, statistics, recording switches, drafts/builds and migration state on their owner.
local schema={
    {"AngryMobs","shown locked minRows maxRows rowHeight rangeSeconds scale autoCombat growUp x y barChanges changeHold progressiveChunks chunkMultiplier healPreview shields"},
    {"ArchmageX","showMinimapButton minimapAngle specTheme x y hubWidthPct hubHeightPct"},
    {"BagAutoSort","enabled"},
    {"BagUpgradeHighlight","enabled red gold style colorAny colorAll"},
    {"DoubleTargetFrame",[[enabled locked topCenter hideOriginal width scale barHeight opacity auraSize power targettarget cast swing buffs debuffs playerBuffs playerDebuffs auraRows barChanges changeHold progressiveChunks chunkMultiplier healPreview costPreview shields regenText point relativePoint x y]]},
    {"ForeverTalentPlanner","maxLevel"},
    {"LevelUpScreenshot","delay"},
    {"MacroIconSearch","enabled"},
    {"MaxRankBars","enabled autoPlace castCheck"},
    {"MouseTooltip","enabled defaultLocation actionBarFixed bagBankFixed x y edge margin instant timing detach linger fade combat combatx combaty park scaleOverride scale maxWidthOverride maxWidth"},
    {"OwnedItems","enabled showMinimapButton minimapAngle browser.x browser.y browser.characterSort browser.filters"},
    {"PaladinHUD","enabled locked autoHideOOC showOnlyWhenActive horizontalMode alwaysShowSpells readyGlow startAtBottom stackOutward maxSlots scale fadeIn fadeOut point relativePoint x y viewMode focusedSpell forceCentered centerOffset podBorderColor iconBorderStyle buttonPadding iconSpacing cooldownFontSize castCountFontSize hotkeyFontSize"},
    {"PersonalCombatStats",[[visible locked scrollingMode feedStandardOrder feedConsolidate feedAlwaysConsolidate feedMergeWindow showSchoolLabels showDesyncColor autoResetOnDesync expandedTimeToLevel expandedDistance distanceDecimals tracking24Hour showMinimapButton minimapAngle distanceUnits alpha scale width liveMaxHeight point relativePoint x y rows feedHidden order categoryOrder expandedGold majorCooldownSpells]]},
    {"PowerCastBar",[[enabled color progressColor backgroundBar specColor globalColorCentered spellColor latency width height budgetWidth budgetHeight edgePadding buffSize showProcIcons hideProcsOnCentered budgetMatchWidth budgetBlocks budgetProgress dividerWidth locked capReagents fractional percent hideFree powerColor blizzardBorder silverBorder blizzardTexture blizzardGlow linger fade x y schoolColors scannerHead scannerGlow scannerTail scannerSeconds scannerTrailPercent scannerGlowPercent]]},
    {"PowerCastCount","enabled size x y color fractional format hideFree reagents"},
    {"ProfessionTooltipInfo","enabled showCurrentSkill showNodes showCorpses showItems showLockpicking"},
    {"QuestFlow","enabled skipLowLevel autoGossip interactionDelay minimapAngle showMinimapButton"},
    {"RoguePlatePoints","enabled size gap x y shape color border background energy energyshape energycolor energymatchwidth energywidth energyheight energygap energyy energytexture energyglow"},
    {"ShieldBar","enabled x y"},
    {"TargetCombatStats","enabled locked predictionFallback showHistory showSubtext rowOrder opacity visible position"},
}
local function Database(addon)
    local loaded=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if type(loaded)=="function" and S.Read(loaded,addon)~=true and S.Read(loaded,"ArchmageX")~=true then return end
    local db=_G[addon.."DB"]
    if S.Table(db) then return db end
end
local function Field(root,path)
    local prefix,key=path:match("^([^.]+)%.([^.]+)$")
    if not prefix then return root,path end
    local parent=root[prefix]
    if S.Table(parent) then return parent,key end
end
function Suite.Capture()
    local snapshot={class=S.Class(),values={}}
    local count,modules=0,0
    for _,entry in ipairs(schema)do
        local addon,paths=entry[1],entry[2]
        local db=Database(addon)
        if db then
            local values={}
            for path in paths:gmatch("%S+")do
                local parent,key=Field(db,path)
                if parent then
                    local value,valid=S.Copy(parent[key])
                    if valid and value~=nil then values[path]={value=value};count=count+1 end
                end
            end
            if next(values)then snapshot.values[addon]=values;modules=modules+1 end
        end
    end
    if count==0 then return nil,0,"No loaded ArchmageX preferences were available." end
    snapshot.modules=modules
    return snapshot,count
end
function Suite.Apply(snapshot,restore)
    if not S.Table(snapshot) or not S.Table(snapshot.values)then return S.Result(0,0,nil,"Invalid addon preferences.")end
    local backup={class=S.Class(),values={}}
    local changed,skipped=0,0
    for _,entry in ipairs(schema)do
        local addon,paths=entry[1],entry[2]
        local values=snapshot.values[addon]
        if S.Table(values)then
            local db=Database(addon)
            local previous={}
            for path in paths:gmatch("%S+")do
                local cell=values[path]
                if S.Table(cell)then
                    local compatible=path~="majorCooldownSpells" or restore or
                        (backup.class~=nil and S.Text(snapshot.class) and backup.class==snapshot.class)
                    local parent,key
                    if db and compatible then parent,key=Field(db,path)end
                    if parent then
                        local old,readable=S.Copy(parent[key])
                        local new,valid=S.Copy(cell.value)
                        if readable and valid and (new~=nil or restore) then
                            if not S.Equal(old,new)then
                                previous[path]={value=old}
                                parent[key]=new;changed=changed+1
                            end
                        else skipped=skipped+1 end
                    else skipped=skipped+1 end
                end
            end
            if next(previous)then backup.values[addon]=previous end
        end
    end
    return S.Result(changed,skipped,changed>0 and backup or nil)
end
