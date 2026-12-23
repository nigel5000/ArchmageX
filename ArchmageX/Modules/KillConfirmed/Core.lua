local addon, _AMX = ...; local K = _AMX and _AMX.Module and _AMX.Module("KillConfirmed") or _AMX
K.title="KillConfirmed"
K.version="0.2.25"

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function IsColor(value)
    return Public(value) and type(value)=="string" and value:match("^%x%x%x%x%x%x$")
end

local function ClampAlpha(value)
    return math.max(0.05,math.min(1,math.floor(value*100+.5)/100))
end

local V2_DEFAULTS={
    waitingColor="FFFFFF", waitingAlpha=0.35,
    readyColor="FFD044", readyAlpha=0.65,
    amounts=true, scale=1, edgeLine=true, edgeThickness=1, gradient=true, noOverlap=true,
    castPreview=true, coreColor="3864E8", coreAlpha=0.72,
    showMax=true, maxColor="66D4FF", maxAlpha=0.25,
    showProjectiles=true, projColor="A855F7", projAlpha=0.72, projEdgeLine=true,
    showMelee=true, meleeColor="F59E0B", meleeAlpha=0.72, meleeEdgeLine=true,
    minOffset=0,
}

local V3_DEFAULTS={
    waitingcolor="FFFFFF", readycolor="FFD044",
    amounts=true, scale=1, lineborder=1, thickness=3,
}

local function LoadSettings()
    if not Public(KillConfirmedDB) or type(KillConfirmedDB)~="table" then KillConfirmedDB={} end
    local db=KillConfirmedDB
    for key,value in pairs({enabled=true,amounts=true,scale=1,lineborder=1,thickness=3,estimate="midpoint",
            waitingcolor="FFFFFF",readycolor="FFD044",targetFrame=false}) do
        if not Public(db[key]) or type(db[key])~=type(value) then db[key]=value end
    end
    if db.estimate~="minimum" and db.estimate~="maximum" then db.estimate="midpoint" end
    if not (db.scale>=0.5 and db.scale<=2) then db.scale=1 end
    if not (db.lineborder>=0 and db.lineborder<=8) then db.lineborder=1 end
    if not (db.thickness>=1 and db.thickness<=20) then db.thickness=3 end
    if not IsColor(db.waitingcolor) then db.waitingcolor="FFFFFF" end
    if not IsColor(db.readycolor) then db.readycolor="FFD044" end
    if not Public(db.classes) or type(db.classes)~="table" then db.classes={} end
    if db.mode~="bar" and db.mode~="blocks" and db.mode~="thresholds" then db.mode="bar" end
    if not Public(db.v2) or type(db.v2)~="table" then db.v2={} end
    local v2=db.v2
    for key,value in pairs(V2_DEFAULTS) do
        if not Public(v2[key]) or type(v2[key])~=type(value) then v2[key]=value end
    end
    for _,key in ipairs({"waitingColor","readyColor","coreColor","maxColor","projColor","meleeColor"}) do
        if IsColor(v2[key]) then v2[key]=v2[key]:upper() else v2[key]=V2_DEFAULTS[key] end
    end
    for _,key in ipairs({"waitingAlpha","readyAlpha","coreAlpha","maxAlpha","projAlpha","meleeAlpha"}) do
        if v2[key]>=0.05 and v2[key]<=1 then v2[key]=ClampAlpha(v2[key]) else v2[key]=V2_DEFAULTS[key] end
    end
    if not (v2.scale>=0.5 and v2.scale<=2) then v2.scale=1 end
    if not (v2.edgeThickness>=0.25 and v2.edgeThickness<=10) then v2.edgeThickness=1
    else v2.edgeThickness=math.floor(v2.edgeThickness*4+.5)/4 end
    v2.minOffset=math.max(-100,math.min(100,math.floor(v2.minOffset+.5)))
    if not Public(v2.spellColors) or type(v2.spellColors)~="table" then v2.spellColors={} end
    if not Public(db.v3) or type(db.v3)~="table" then db.v3={} end
    local v3=db.v3
    for key,value in pairs(V3_DEFAULTS) do
        if not Public(v3[key]) or type(v3[key])~=type(value) then v3[key]=value end
    end
    if not (v3.scale>=0.5 and v3.scale<=2) then v3.scale=1 end
    if not (v3.lineborder>=0 and v3.lineborder<=8) then v3.lineborder=1 end
    if not (v3.thickness>=1 and v3.thickness<=20) then v3.thickness=3 end
    if IsColor(v3.waitingcolor) then v3.waitingcolor=v3.waitingcolor:upper() else v3.waitingcolor=V3_DEFAULTS.waitingcolor end
    if IsColor(v3.readycolor) then v3.readycolor=v3.readycolor:upper() else v3.readycolor=V3_DEFAULTS.readycolor end
    if not Public(v3.classes) or type(v3.classes)~="table" then v3.classes={} end
    if not Public(v3.spellColors) or type(v3.spellColors)~="table" then v3.spellColors={} end
    K.db=db
end

local function NormalizeClassPicks(bucket,token)
    local picks=bucket[token]
    if not Public(picks) or type(picks)~="table" then picks={} end
    local valid={}
    for index=1,2 do
        local key=picks[index]
        if Public(key) and type(key)=="string" and key~="" and key~=valid[1] then
            valid[#valid+1]=key
        end
    end
    bucket[token]=valid
end

local function ReadClass()
    local name,token=UnitClass("player")
    if not Public(token) or type(token)~="string" or token=="" then return end
    K.class,K.className=token,Public(name) and name or token
    -- Keep learned spell families selected through rank changes or respecs.
    NormalizeClassPicks(K.db.classes,token)
    NormalizeClassPicks(K.db.v3.classes,token)
end

local empty={}
function K.GetSelectedSpells(mode)
    if not K.class or not K.db then return empty end
    local m=mode or K.db.mode
    if m=="thresholds" then
        return K.db.v3 and K.db.v3.classes and K.db.v3.classes[K.class] or empty
    end
    return K.db.classes[K.class] or empty
end

function K.GetSelectedThresholdSpells()
    return K.GetSelectedSpells("thresholds")
end

local function Palette(class,spell)
    local palettes=K.db.spellColors
    if not Public(palettes) or type(palettes)~="table" then return end
    local classColors=palettes[class]
    if not Public(classColors) or type(classColors)~="table" then return end
    local colors=classColors[spell]
    if Public(colors) and type(colors)=="table" then return colors end
end

function K.GetSpellColors(spell)
    local colors=Palette(K.class,spell)
    local ready,waiting
    if colors then ready,waiting=colors.readycolor,colors.waitingcolor end
    return IsColor(ready) and ready or K.db.readycolor,IsColor(waiting) and waiting or K.db.waitingcolor
end

function K.SetSpellColor(class,spell,key,value)
    if not IsColor(value) then return end
    local colors=Palette(class,spell)
    if not colors then
        local db=K.db
        if not Public(db.spellColors) or type(db.spellColors)~="table" then db.spellColors={} end
        local classColors=db.spellColors[class]
        if not Public(classColors) or type(classColors)~="table" then
            classColors={}
            db.spellColors[class]=classColors
        end
        colors={}
        classColors[spell]=colors
    end
    colors[key]=value:upper()
    K.RefreshPlates()
    K.RefreshSettings()
end

local function V2Palette(class,spell)
    local palettes=K.db and K.db.v2 and K.db.v2.spellColors
    if not Public(palettes) or type(palettes)~="table" then return end
    local classColors=palettes[class]
    if not Public(classColors) or type(classColors)~="table" then return end
    local colors=classColors[spell]
    if Public(colors) and type(colors)=="table" then return colors end
end

local function EnsureV2Palette(class,spell)
    local colors=V2Palette(class,spell)
    if colors then return colors end
    local v2=K.db.v2
    if not Public(v2.spellColors) or type(v2.spellColors)~="table" then v2.spellColors={} end
    local classColors=v2.spellColors[class]
    if not Public(classColors) or type(classColors)~="table" then
        classColors={}
        v2.spellColors[class]=classColors
    end
    colors={}
    classColors[spell]=colors
    return colors
end

function K.GetV2SpellStyle(spell)
    local v2=K.db.v2
    local colors=spell and V2Palette(K.class,spell)
    local rc=colors and IsColor(colors.readyColor) and colors.readyColor or v2.readyColor
    local ra=colors and Public(colors.readyAlpha) and type(colors.readyAlpha)=="number"
        and colors.readyAlpha>=0.05 and colors.readyAlpha<=1 and ClampAlpha(colors.readyAlpha) or v2.readyAlpha
    local wc=colors and IsColor(colors.waitingColor) and colors.waitingColor or v2.waitingColor
    local wa=colors and Public(colors.waitingAlpha) and type(colors.waitingAlpha)=="number"
        and colors.waitingAlpha>=0.05 and colors.waitingAlpha<=1 and ClampAlpha(colors.waitingAlpha) or v2.waitingAlpha
    return rc,ra,wc,wa
end

function K.SetV2SpellColor(class,spell,key,value)
    if not K.db or not IsColor(value) then return end
    local colors=EnsureV2Palette(class,spell)
    colors[key]=value:upper()
    K.RefreshPlates()
    K.RefreshSettings()
end

function K.SetV2SpellAlpha(class,spell,key,value)
    if not K.db or not Public(value) or type(value)~="number" then return end
    local colors=EnsureV2Palette(class,spell)
    colors[key]=ClampAlpha(value)
    K.RefreshPlates()
    K.RefreshSettings()
end

function K.SetV2Option(key,value)
    if not K.db or not Public(value) then return end
    local v2=K.db.v2
    local kind=type(V2_DEFAULTS[key])
    if kind=="nil" then return end
    if key:find("Color",1,true) then
        if not IsColor(value) then return end
        v2[key]=value:upper()
    elseif key:find("Alpha",1,true) then
        if type(value)~="number" then return end
        v2[key]=ClampAlpha(value)
    elseif key=="scale" then
        if type(value)~="number" then return end
        v2.scale=math.max(0.5,math.min(2,math.floor(value*10+.5)/10))
    elseif key=="edgeThickness" then
        if type(value)~="number" then return end
        v2.edgeThickness=math.max(0.25,math.min(10,math.floor(value*4+.5)/4))
    elseif key=="minOffset" then
        if type(value)~="number" then return end
        v2.minOffset=math.max(-100,math.min(100,math.floor(value+.5)))
    elseif kind=="boolean" then
        v2[key]=value==true
    end
    K.RefreshPlates()
    K.RefreshSettings()
end

local function V3Palette(class,spell)
    local palettes=K.db and K.db.v3 and K.db.v3.spellColors
    if not Public(palettes) or type(palettes)~="table" then return end
    local classColors=palettes[class]
    if not Public(classColors) or type(classColors)~="table" then return end
    local colors=classColors[spell]
    if Public(colors) and type(colors)=="table" then return colors end
end

function K.GetV3SpellColors(spell)
    local v3=K.db.v3
    local colors=spell and V3Palette(K.class,spell)
    local ready,waiting
    if colors then ready,waiting=colors.readycolor,colors.waitingcolor end
    return IsColor(ready) and ready or v3.readycolor,IsColor(waiting) and waiting or v3.waitingcolor
end

function K.SetV3SpellColor(class,spell,key,value)
    if not K.db or not IsColor(value) then return end
    local colors=V3Palette(class,spell)
    if not colors then
        local v3=K.db.v3
        if not Public(v3.spellColors) or type(v3.spellColors)~="table" then v3.spellColors={} end
        local classColors=v3.spellColors[class]
        if not Public(classColors) or type(classColors)~="table" then
            classColors={}
            v3.spellColors[class]=classColors
        end
        colors={}
        classColors[spell]=colors
    end
    colors[key]=value:upper()
    K.RefreshPlates()
    K.RefreshSettings()
end

function K.SetV3Option(key,value)
    if not K.db or not Public(value) then return end
    local v3=K.db.v3
    local kind=type(V3_DEFAULTS[key])
    if kind=="nil" then return end
    if key=="waitingcolor" or key=="readycolor" then
        if not IsColor(value) then return end
        v3[key]=value:upper()
    elseif key=="scale" then
        if type(value)~="number" then return end
        v3.scale=math.max(0.5,math.min(2,math.floor(value*10+.5)/10))
    elseif key=="lineborder" then
        if type(value)~="number" then return end
        v3.lineborder=math.max(0,math.min(8,math.floor(value*2+.5)/2))
    elseif key=="thickness" then
        if type(value)~="number" then return end
        v3.thickness=math.max(1,math.min(20,math.floor(value*2+.5)/2))
    elseif kind=="boolean" then
        v3[key]=value==true
    end
    K.RefreshPlates()
    K.RefreshSettings()
end

function K.HasActiveWork()
    return K.db and K.db.enabled and (#K.GetSelectedSpells()>0
        or (K.db.mode=="blocks" and K.db.v2 and K.db.v2.castPreview==true)) or false
end

function K.ToggleSpell(key)
    if not K.db or not K.class then return false,"Waiting for your class." end
    local isThresh=K.db.mode=="thresholds"
    local picks=K.GetSelectedSpells(isThresh and "thresholds" or "bar")
    local index
    for i=1,#picks do
        if picks[i]==key then index=i;break end
    end
    if index then
        table.remove(picks,index)
    else
        local catalog=isThresh and K.thresholdByKey or K.byKey
        if not catalog or not catalog[key] then return false,"This spell is unavailable." end
        if #picks>=2 then return false,"Remove a selected spell first." end
        picks[#picks+1]=key
    end
    K.ClearDamageCache()
    K.RefreshPlates()
    K.RefreshSettings()
    return true
end

local queued,bookChanged=false,false
local function Refresh()
    queued=false
    local rebuild=bookChanged
    bookChanged=false
    if rebuild then
        ReadClass()
        K.RebuildSpellbook()
    end
    if K.SnapshotWeaponDamage then K.SnapshotWeaponDamage() end
    K.ClearDamageCache()
    K.RefreshPlates()
    if rebuild then K.RefreshSettings()
    elseif K.RefreshSlotEstimates then K.RefreshSlotEstimates() end
end

local function QueueRefresh(rebuild)
    if rebuild then bookChanged=true end
    if queued or not K.db then return end
    if not bookChanged and not K.HasActiveWork() then return end
    queued=true
    if C_Timer and C_Timer.After then C_Timer.After(0.1,Refresh) else Refresh() end
end

local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,arg1,arg2)
    if event=="ADDON_LOADED" then
        if arg1~=addon then return end
        LoadSettings()
        ReadClass()
        self:UnregisterEvent("ADDON_LOADED")
        for _,name in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","SPELLS_CHANGED",
                "PLAYER_EQUIPMENT_CHANGED","PLAYER_DAMAGE_DONE_MODS","PLAYER_TALENT_UPDATE",
                "SPELL_DATA_LOAD_RESULT","PLAYER_REGEN_ENABLED"}) do
            pcall(self.RegisterEvent,self,name)
        end
        for _,name in ipairs({"UNIT_ATTACK_POWER","UNIT_RANGED_ATTACK_POWER","UNIT_STATS","UNIT_DAMAGE","UNIT_AURA"}) do
            pcall(self.RegisterUnitEvent,self,name,"player")
        end
        QueueRefresh(true)
    elseif event=="SPELL_DATA_LOAD_RESULT" then
        if K.SpellDataLoaded(arg1,arg2) then QueueRefresh(true) end
    else
        QueueRefresh(event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="SPELLS_CHANGED" or event=="PLAYER_TALENT_UPDATE")
    end
end)
