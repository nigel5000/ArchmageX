local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
-- Miss feedback can report the default physical school for spells. These
-- public spell definitions supplement schools learned from delivered hits.
-- They never establish who attacked, nor substitute for an observed outcome.
local physical={53,78,100,772,845,1464,1752,2098,2643,5308,6760,8676,12294,19434}
local magic={10,116,120,122,133,172,331,339,348,403,421,585,589,635,686,689,740,879,980,
    1064,1120,1449,1949,2120,2136,2812,2912,2948,3044,5176,5185,5570,5740,6353,6789,
    8004,8042,8050,8056,8092,8680,8921,8936,11113,11366,14914,15237,15407,16914,
    17962,29722,30451,30455,34914,51505,1237313}
local definitions, learned={},{}
for _,spell in ipairs(physical) do definitions[spell]="physical" end
for _,spell in ipairs(magic) do definitions[spell]="magic" end

local function Plain(value)
    if PCS.Public(value) and type(value)=="string" and value~="" then
        return value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):lower()
    end
end
local damageWords={enUS="damage",enGB="damage",deDE="schaden",frFR="dégâts",esES="daño",esMX="daño",
    itIT="dann",ptBR="dano",ruRU="урон",koKR="피해",zhCN="伤害",zhTW="傷害"}
local englishSchools={[1]="physical",[2]="holy",[4]="fire",[8]="nature",[16]="frost",[32]="shadow",[64]="arcane"}
local function DescriptionBucket(spell)
    local text=Plain(PCS.Read(C_Spell and C_Spell.GetSpellDescription,spell))
    if not text then return end
    local locale=PCS.Read(GetLocale) or "enUS"
    local damage=damageWords[locale]
    if not damage then return end
    local english=locale=="enUS" or locale=="enGB"
    local schoolAPI=C_Spell and C_Spell.GetSchoolString or GetSchoolString
    local unknown=Plain(PCS.Read(schoolAPI,0))
    local found
    for mask,word in pairs(englishSchools) do
        if not english then
            word=Plain(PCS.Read(schoolAPI,mask))
            if word==unknown then word=nil end
        end
        if word then
            local from=1
            while true do
                local first,last=text:find(word,from,true)
                if not first then break end
                local matches
                if english then
                    matches=(first==1 or not text:sub(first-1,first-1):match("%a")) and
                        text:sub(last+1):match("^%s+damage%f[%A]")
                else matches=text:sub(math.max(1,first-25),last+25):find(damage,1,true) end
                if matches then
                    local candidate=mask==1 and "physical" or "magic"
                    if found and found~=candidate then return end
                    found=candidate
                end
                from=last+1
            end
        end
    end
    return found
end

function PCS.SpellBucket(spell)
    if not PCS.Number(spell) or spell<=0 then return end
    if learned[spell] then return learned[spell] end
    -- Prefer public text for custom Forever spells whose definitions differ
    -- from their original spell family. Do not cache an unavailable query.
    local bucket=DescriptionBucket(spell)
    local base=PCS.Read(C_Spell and C_Spell.GetBaseSpell,spell)
    bucket=bucket or definitions[spell] or PCS.Number(base) and definitions[base] or nil
    if not bucket then
        local name=Plain(PCS.Read(C_Spell and C_Spell.GetSpellName,spell))
        if name then
            for id,candidate in pairs(definitions) do
                if Plain(PCS.Read(C_Spell and C_Spell.GetSpellName,id))==name then
                    if bucket and bucket~=candidate then return end
                    bucket=candidate
                end
            end
        end
    end
    if bucket then learned[spell]=bucket end
    return bucket
end
