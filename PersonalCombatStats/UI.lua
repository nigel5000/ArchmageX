local _, PCS = ...
local defs = {
    {id="hit", name="Melee Hits", bucket="physical", rate="hit", icon="Ability_DualWield",
        help="Landed physical outcomes / physical attempts. Includes melee, physical ranged damage and physical abilities such as Sinister Strike. This is a damage-school estimate, not an auto-attack-only rate. Full blocks and absorbs count as landed."},
    {id="spellhit", name="Spell Hits", bucket="magic", rate="hit", icon="Spell_Frost_FrostBolt02",
        help="Landed nonphysical outcomes / nonphysical attempts. Includes all magic schools and mixed schools with a nonphysical component. Physical spells stay in the physical group. Delivered periodic ticks can qualify. Full absorbs count as landed."},
    {id="crit", name="Melee Critical Strikes", labelWidth=205, bucket="physical", rate="crit", icon="Ability_BackStab",
        help="Critical physical damage events / positive physical damage events with readable critical flags. Includes physical abilities and ranged damage. Misses, zero damage and unreadable critical flags are excluded from the denominator."},
    {id="spellcrit", name="Spell Critical Strikes", labelWidth=205, bucket="magic", rate="crit", icon="Spell_Fire_FlameBolt",
        help="Critical nonphysical damage events / positive nonphysical damage events with readable critical flags. Physical spells stay in the physical group. Misses, zero damage and unreadable critical flags are excluded from the denominator."},
    {id="spellsCast", name="Spells Cast", icon="INV_Misc_Book_09", counter=true,
        help="Your successful spell and ability activations since Reset stats. Combines spells such as Frostbolt with physical abilities such as Sinister Strike and Heroic Strike. Beneficial casts count too. A cast can count even if it misses. Ordinary melee swings and damage ticks do not add casts. Continues while hit/damage sampling is paused and saves per character."},
    {id="largest", name="Largest Hit", icon="INV_Sword_48",
        help="Largest single positive damage event since Reset. Delivered periodic ticks and procs can qualify. The native event does not identify the spell."},
    {id="smallest", name="Smallest Hit", icon="Ability_Rogue_Feint",
        help="Smallest single positive damage event since Reset. Misses, full absorbs and zero-damage events cannot set this record. A periodic tick or proc can qualify."},
    {id="kills", name="Kills", icon="Ability_Warrior_VictoryRush", counter=true,
        help="Kills credited to your character since Reset stats: your readable killing blows and verified kill XP, including XP you earn in a group. If both sources report the same kill, it counts once. Death does not reset this count. Tracking continues while hit/damage sampling is paused."},
    {id="deaths", name="Deaths", icon="Spell_Shadow_DeathCoil", counter=true,
        help="Your deaths recorded since installing the counter or Reset stats. Continues while hit/damage sampling is paused, including groups or pets. Saved per character. Releasing spirit and reloading while dead do not add another death."},
    {id="damageDone", name="Total Damage Done", icon="Spell_Fire_Immolation", counter=true,
        help="Outgoing damage since Reset. Live values use the solo event sample. With post-combat verification enabled, a reliably matched native fight replaces that fight's estimate with your native damage total, including damage missed by live sampling. Existing recorded damage is preserved on upgrade."},
    {id="damageTaken", name="Total Damage Taken", icon="Ability_Warrior_DefensiveStance", counter=true,
        help="Damage received since Reset, from all enemies. Live values use readable player WOUND amounts. Post-combat verification can replace a captured fight's estimate with your native damage-taken total. Independent of outgoing-sample pause."},
    {id="healthRestored", name="Total Health Restored", icon="Spell_Holy_Heal", counter=true,
        help="Self-healing, bandages, healing potions and food recovery. Uses public self-named heals, readable pool gains or HEAL events matched to your completed self-cast/item use while solo, and native self-target healing when available. A known self-bandage channel can support public ticks when its aura is hidden. Source-less attribution is an estimate. Foreign heals are excluded. Natural regeneration is off by default."},
    {id="manaSpent", name="Total Mana Spent", icon="Spell_Shadow_ManaBurn", counter=true,
        help="Readable mana costs on successful player spell/ability activations, merged with observed mana decreases to avoid counting both reports. Hidden pool readings alone do not mark this row desynced when costs are readable. Free/non-mana costs count as zero. A genuinely unreadable cost without a matching readable pool interval, or an unobservable mana-draining channel, flags missing coverage. Other source-less losses still require readable pool changes; a normal color does not prove those were all observable."},
    {id="manaRestored", name="Total Mana Restored", icon="INV_Potion_76", counter=true,
        help="Public mana ENERGIZE/combat-text events, observed drinking recovery, and readable pool gains matched to your successful mana-restoring spell, channel or potion. Duplicate reports are merged. Natural regeneration is off by default. Effect identification and passive-regen separation are estimates when event details are missing. Protected amounts cannot be accumulated. Independent of outgoing-sample pause."},
    {id="experience", name="Experience Gained", icon="INV_Misc_Book_11", counter=true,
        help="Actual player experience gained since Reset, including kills, quests, exploration and rested bonuses. Carries across ordinary level-ups. Existing XP at install/login is a baseline, not new XP. Saves per character and continues while other sampling is paused. XP losses do not subtract from this total. Unreadable gaps and unknown multi-level jumps are rebased."},
    {id="xpPerHour", name="Experience per Hour", icon="INV_Misc_PocketWatch_01", counter=true,
        help="XP gained during this rate-tracking period / time online, scaled to one hour. Refreshes after each confirmed personal kill and whenever XP is awarded, including party kills, quests and rested bonuses. The displayed rate holds between updates. Includes travel and idle time, excludes time logged out, and saves across reloads/logins. Reset stats restarts the rate. On upgrade its timer starts fresh without changing your existing XP total."},
    {id="timeToLevel", name="Time To Next Level", icon="INV_Misc_PocketWatch_01", counter=true,
        help="Estimated time to finish your current level: XP still needed / the displayed Experience per Hour rate. Expanded Time To Next Level shows minutes and hours together. Turn it off for minutes up to 60 minutes, then hours only above 60 minutes. Each unit rounds to a whole number at 1 or above; below 1 it uses up to two decimals with trailing zeros removed. Refreshes as XP and the sampled rate change, rather than counting down without XP gains. Shows -- until a positive rate and readable next-level requirement are available. Level-up transitions wait for consistent XP values. Has its own visibility and row order controls."},
    {id="distance", name="Distance Traveled", icon="Ability_Rogue_Sprint", counter=true,
        help="Approximate movement distance since Reset, sampled about ten times per second. Uses world X, Y and Z when available; otherwise estimates from current movement speed, including in dungeons. Vertical travel is measured only when coordinates are available. Expanded Distance Traveled shows both Ft / Mi or M / KM together. Turn it off for Ft or M only. The distance-decimals setting enables Ft/M decimals, off by default; Mi/KM keep their decimals. The tooltip keeps both units. Choose units in settings. Includes movement on foot, swimming, jumping/falling and ordinary mounts. Flight paths and vehicles are excluded. Loading, map changes and abrupt coordinate jumps rebase the sample. Saves per character and continues while sampling is paused."},
    {id="healthPer5", name="Health per 5", icon="Spell_Holy_Renew", counter=true, liveValue=true,
        help="Your active health regeneration rate per five seconds. Uses the game's combat rate while in combat and normal rate otherwise, including reported modifiers. Shows 0.0 when the active rate is zero or you are dead, and -- if the required rate/state is unreadable. Refreshes about ten times per second. The tooltip keeps both normal and combat rates. Independent of restored totals and sampling pauses."},
    {id="manaPer5", name="Mana per 5", icon="Spell_Shadow_SiphonMana", counter=true, liveValue=true,
        help="Your active mana regeneration rate per five seconds. A readable positive mana cost selects the game's reduced rate for five seconds, then returns to the normal rate. Free/failed casts do not restart that timer. Unknown costs or source-less pool losses can show -- until a five-second window clears. Initial login/reload/world transitions can need the same short warmup. Dead/no-mana characters show 0.0. Talent-based regeneration may remain nonzero during suppression. The timer is an event-based estimate, independent of restored totals and sampling pauses."},
    {id="goldEarned", name="Gold Earned", iconPath="Interface\\MoneyFrame\\UI-GoldIcon", counter=true,
        help="All observed increases in your character's money since money tracking began or Reset stats. Includes loot, quests, sales, mail, trades and other incoming money. Existing money at login is a baseline. Stores exact copper. Enable this row in Expanded Gold Units in Settings to show gold, silver and copper; otherwise it shows whole gold with commas. Continues in groups and while other sampling is paused."},
    {id="goldLost", name="Gold Lost", iconPath="Interface\\MoneyFrame\\UI-GoldIcon", counter=true,
        help="All observed decreases in your character's money since money tracking began or Reset stats. Includes purchases, repairs, training, travel, mail, trades and other outgoing money. Stores exact copper. Enable this row in Expanded Gold Units in Settings to show gold, silver and copper; otherwise it shows whole gold with commas. Continues independently of hit/damage sampling."},
    {id="goldNet", name="Gold (Net)", iconPath="Interface\\MoneyFrame\\UI-GoldIcon", counter=true,
        help="Net change across all recorded wallet gains and losses. Negative values mean more money went out than came in. Shows whole gold by default; values smaller than one gold display as 0g. Enable this row in Expanded Gold Units in Settings to show all three units. Hover for the exact amount."},
    {id="goldPerHour", name="Gold per Hour", icon="INV_Misc_PocketWatch_01", counter=true,
        help="Net money gained / online money-tracking time, scaled to one hour. Display refreshes every 10 seconds; money totals and time keep updating normally. Includes idle/travel time, excludes logged-out time, and continues in groups and while sampling is paused. Reset stats restarts the live rate immediately. Shows whole gold by default; enable this row in Expanded Gold Units in Settings for all units. Losses can produce a negative rate."},
}
PCS.RegisterCatalog(defs)
PCS.rows = defs

local function RowName(def)
    if def.id=="goldEarned" and PCS.db.excludeUncategorizedIncome then return "Gold Earned (Categorized)" end
    if not def.bucket or not PCS.db.showSchoolLabels then return def.name end
    return def.name..(def.bucket=="physical" and " (Physical)" or " (Magic)")
end

local function RowLabelWidth(def)
    if def.bucket and not PCS.db.showSchoolLabels then return 130 end
    return def.labelWidth or 130
end

local math_max, math_min, math_floor = math.max, math.min, math.floor
local unpack = unpack or table.unpack
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local C = {
    black        = { 0.000, 0.000, 0.000, 1.00 },
    hull         = { 0.025, 0.029, 0.037, 0.97 },
    chrome       = { 0.043, 0.048, 0.060, 1.00 },
    surface      = { 0.036, 0.041, 0.052, 0.98 },
    card         = { 0.050, 0.056, 0.070, 0.96 },
    cardAlt      = { 0.041, 0.046, 0.058, 0.96 },
    cardHover    = { 0.074, 0.082, 0.100, 0.98 },
    well         = { 0.017, 0.020, 0.026, 0.99 },
    plotBg       = { 0.020, 0.024, 0.032, 0.99 },
    border       = { 0.165, 0.182, 0.218, 0.95 },
    hairline     = { 0.105, 0.116, 0.142, 0.88 },
    gridMajor    = { 0.175, 0.200, 0.238, 0.52 },
    gridMinor    = { 0.135, 0.155, 0.188, 0.28 },
    btn          = { 0.068, 0.075, 0.092, 1.00 },
    btnHover     = { 0.128, 0.116, 0.136, 1.00 },
    btnDown      = { 0.048, 0.053, 0.066, 1.00 },
    closeHover   = { 0.720, 0.110, 0.140, 1.00 },
    closeBorder  = { 1.000, 0.320, 0.350, 1.00 },
    accent       = { 0.910, 0.129, 0.153, 1.00 },
    accentBright = { 1.000, 0.294, 0.318, 1.00 },
    accentSoft   = { 0.786, 0.146, 0.165, 0.92 },
    accentDim    = { 0.546, 0.095, 0.115, 0.82 },
    accentPill   = { 0.165, 0.051, 0.063, 1.00 },
    accentBtn    = { 0.235, 0.063, 0.078, 1.00 },
    accentBtnHov = { 0.365, 0.090, 0.110, 1.00 },
    accentBtnDn  = { 0.157, 0.043, 0.055, 1.00 },
    text         = { 0.945, 0.957, 0.973, 1.00 },
    btnText      = { 0.860, 0.890, 0.930, 1.00 },
    muted        = { 0.565, 0.605, 0.665, 1.00 },
    dim          = { 0.395, 0.430, 0.488, 1.00 },
    sheen        = { 1.000, 1.000, 1.000, 0.04 },
    thumbScroll  = { 0.820, 0.165, 0.192, 0.70 },
    thumbScrollH = { 1.000, 0.294, 0.318, 0.95 },
}
local UI = { C = C }
PCS.UI = UI
local themeHooks, syncedTheme = {}, false
function UI.OnTheme(fn)
    if type(fn) ~= "function" then return end
    for _, existing in ipairs(themeHooks) do if existing == fn then return end end
    themeHooks[#themeHooks + 1] = fn
end
function PCS.RefreshTheme()
    local r, g, b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t) == "table" and PCS.Number(t.r) and PCS.Number(t.g) and PCS.Number(t.b) then
            r, g, b = t.r, t.g, t.b
        end
    end
    local br, bg, bb = math_min(1, r * 1.12 + 0.16), math_min(1, g * 1.12 + 0.16), math_min(1, b * 1.12 + 0.16)
    C.accent[1], C.accent[2], C.accent[3] = r, g, b
    C.accentBright[1], C.accentBright[2], C.accentBright[3] = br, bg, bb
    C.accentSoft[1], C.accentSoft[2], C.accentSoft[3] = r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04
    C.accentDim[1], C.accentDim[2], C.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
    C.accentPill[1], C.accentPill[2], C.accentPill[3] = 0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155
    C.accentBtn[1], C.accentBtn[2], C.accentBtn[3] = 0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225
    C.accentBtnHov[1], C.accentBtnHov[2], C.accentBtnHov[3] = 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355
    C.accentBtnDn[1], C.accentBtnDn[2], C.accentBtnDn[3] = 0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150
    C.btnHover[1], C.btnHover[2], C.btnHover[3] = 0.075 + r * 0.055, 0.082 + g * 0.048, 0.098 + b * 0.050
    C.thumbScroll[1], C.thumbScroll[2], C.thumbScroll[3] = math_min(1, r * 0.85 + 0.05), math_min(1, g * 0.85 + 0.05), math_min(1, b * 0.85 + 0.05)
    C.thumbScrollH[1], C.thumbScrollH[2], C.thumbScrollH[3] = br, bg, bb
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end
function PCS.SyncTheme()
    local hub = _G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange) == "function" then
        syncedTheme = true
        pcall(hub.OnThemeChange, hub, PCS.RefreshTheme)
    end
    PCS.RefreshTheme()
end
function UI.Snap(tex)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(true) end
    if tex.SetTexelSnappingBias then tex:SetTexelSnappingBias(0) end
    return tex
end
function UI.Fill(parent, layer, color, sub)
    local t = UI.Snap(parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub))
    t:SetColorTexture(unpack(color))
    return t
end
function UI.Level(target, base, offset)
    if target and target.SetFrameLevel then
        local root = type(base) == "number" and base or (PCS.Read(base and base.GetFrameLevel, base) or 1)
        pcall(target.SetFrameLevel, target, root + (offset or 0))
    end
    return target
end
function UI.Border(target, color, thickness, layer, inset, sub)
    local t, i = thickness or 1, inset or 0
    local top = UI.Fill(target, layer or "BORDER", color, sub)
    top:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i); top:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i); top:SetHeight(t)
    local bottom = UI.Fill(target, layer or "BORDER", color, sub)
    bottom:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i); bottom:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i); bottom:SetHeight(t)
    local left = UI.Fill(target, layer or "BORDER", color, sub)
    left:SetPoint("TOPLEFT", target, "TOPLEFT", i, -i - t); left:SetPoint("BOTTOMLEFT", target, "BOTTOMLEFT", i, i + t); left:SetWidth(t)
    local right = UI.Fill(target, layer or "BORDER", color, sub)
    right:SetPoint("TOPRIGHT", target, "TOPRIGHT", -i, -i - t); right:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", -i, i + t); right:SetWidth(t)
    local edges = { top = top, bottom = bottom, left = left, right = right }
    function edges:SetColor(col)
        local r, g, b, a = unpack(col)
        top:SetColorTexture(r, g, b, a); bottom:SetColorTexture(r, g, b, a)
        left:SetColorTexture(r, g, b, a); right:SetColorTexture(r, g, b, a)
    end
    function edges:SetShown(shown)
        top:SetShown(shown); bottom:SetShown(shown); left:SetShown(shown); right:SetShown(shown)
    end
    return edges
end
function UI.CornerTicks(target, color, lenH, lenV, thickness, inset, levelOffset)
    local overlay = CreateFrame("Frame", nil, target); overlay:SetAllPoints(target)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    UI.Level(overlay, target, levelOffset or 10)
    local lh, lv, t, i = lenH or 7, lenV or 5, thickness or 1, inset or 2
    local parts = {}
    for _, spec in ipairs({ { "TOPLEFT", i, -i }, { "TOPRIGHT", -i, -i }, { "BOTTOMLEFT", i, i }, { "BOTTOMRIGHT", -i, i } }) do
        local h = UI.Fill(overlay, "OVERLAY", color); h:SetPoint(spec[1], overlay, spec[1], spec[2], spec[3]); h:SetSize(lh, t)
        local v = UI.Fill(overlay, "OVERLAY", color); v:SetPoint(spec[1], overlay, spec[1], spec[2], spec[3]); v:SetSize(t, lv)
        parts[#parts + 1] = h; parts[#parts + 1] = v
    end
    overlay.textures = parts
    function overlay:SetColor(col)
        local r, g, b, a = unpack(col)
        for _, tex in ipairs(parts) do tex:SetColorTexture(r, g, b, a) end
    end
    return overlay
end
function UI.ResizeGrip(parent, size, offset)
    local s, d = size or 14, offset or 2
    local grip = CreateFrame("Button", nil, parent)
    grip:SetSize(s, s); grip:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -d, d)
    UI.Level(grip, parent, 5)
    local bars = {}
    for idx, len in ipairs({ 3, 6, 9 }) do
        local off = (idx - 1) * 3 + 2
        local seg = UI.Fill(grip, "OVERLAY", C.muted); seg:SetSize(len, 1); seg:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -off, off)
        local cap = UI.Fill(grip, "OVERLAY", C.muted); cap:SetSize(1, len); cap:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -off, off)
        bars[#bars + 1] = seg; bars[#bars + 1] = cap
    end
    grip.hovered = false
    local function Paint()
        local col = grip.hovered and C.accentBright or C.muted
        for _, tex in ipairs(bars) do tex:SetColorTexture(unpack(col)) end
    end
    grip:SetScript("OnEnter", function(self) self.hovered = true; Paint() end)
    grip:SetScript("OnLeave", function(self) self.hovered = false; Paint() end)
    UI.OnTheme(Paint); Paint()
    return grip
end
function UI.ScrollBar(parent, orientation, width, height, changed)
    local isHoriz = orientation == "HORIZONTAL"
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetSize(width, height); slider:SetOrientation(orientation)
    slider.bg = UI.Fill(slider, "BACKGROUND", C.well); slider.bg:SetAllPoints(slider)
    slider.border = UI.Border(slider, C.hairline, 1, "BORDER", 0)
    local thumb = UI.Fill(slider, "OVERLAY", C.thumbScroll)
    if isHoriz then thumb:SetSize(28, math_max(4, height - 2)) else thumb:SetSize(math_max(4, width - 2), 36) end
    slider:SetThumbTexture(thumb); slider.thumb = thumb
    slider:SetMinMaxValues(0, 0); slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetValue(0); slider:EnableMouse(true)
    slider:SetScript("OnValueChanged", changed)
    slider.hovered = false
    local function Paint()
        thumb:SetColorTexture(unpack(slider.hovered and C.thumbScrollH or C.thumbScroll))
        slider.border:SetColor(slider.hovered and C.border or C.hairline)
    end
    function slider:UpdateThumb(viewSpan, contentSpan)
        local ratio = math_max(0.10, math_min(0.85, (viewSpan or 1) / math_max(1, contentSpan or 1)))
        if isHoriz then
            local barLen = PCS.Read(slider.GetWidth, slider) or width or viewSpan
            thumb:SetWidth(math_max(26, math_floor(barLen * ratio)))
            thumb:SetHeight(math_max(4, (PCS.Read(slider.GetHeight, slider) or height) - 2))
        else
            local barLen = PCS.Read(slider.GetHeight, slider) or height or viewSpan
            thumb:SetHeight(math_max(26, math_floor(barLen * ratio)))
            thumb:SetWidth(math_max(4, (PCS.Read(slider.GetWidth, slider) or width) - 2))
        end
    end
    slider:SetScript("OnEnter", function() slider.hovered = true; Paint() end)
    slider:SetScript("OnLeave", function() slider.hovered = false; Paint() end)
    UI.OnTheme(Paint); Paint()
    return slider
end
function UI.ScrollWell(parent, width, height, onVerticalScroll, padTop, padBottom)
    local pt, pb = padTop or 4, padBottom or 4
    local well = CreateFrame("Frame", nil, parent)
    well:SetSize((width or 200) + 18, (height or 120) + pt + pb)
    UI.Level(well, parent, 1)
    well.bg = UI.Fill(well, "BACKGROUND", C.well); well.bg:SetAllPoints(well)
    well.outer = UI.Border(well, C.black, 1, "BORDER", 0)
    well.border = UI.Border(well, C.border, 1, "ARTWORK", 1)
    local scroll = CreateFrame("ScrollFrame", nil, well)
    scroll:SetSize(width or 200, height or 120)
    scroll:SetPoint("TOPLEFT", well, "TOPLEFT", 5, -pt)
    scroll:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -15, pb)
    UI.Level(scroll, well, 2)
    if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
    scroll:EnableMouseWheel(true)
    local range = 0
    local sb = UI.ScrollBar(well, "VERTICAL", 8, math_max(24, (height or 120) - pt - pb), function(_, value)
        if scroll.syncing then return end
        scroll:SetVerticalScroll(value)
    end)
    sb:SetPoint("TOPRIGHT", well, "TOPRIGHT", -4, -pt)
    sb:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -4, pb)
    UI.Level(sb, well, 4)
    scroll.ScrollBar = sb
    scroll.well = well
    function scroll:SyncBar()
        local viewH = PCS.Read(scroll.GetHeight, scroll) or height or 120
        local child = scroll._scrollChild or (scroll.GetScrollChild and PCS.Read(scroll.GetScrollChild, scroll))
        local childH = (child and PCS.Read(child.GetHeight, child)) or viewH
        range = math_max(0, childH - viewH)
        sb:SetMinMaxValues(0, range)
        local cur = PCS.Read(scroll.GetVerticalScroll, scroll) or 0
        scroll.syncing = true
        sb:SetValue(math_max(0, math_min(range, cur)))
        scroll.syncing = false
        sb:UpdateThumb(viewH, childH)
        sb:SetShown(range > 1)
    end
    local origSetChild = scroll.SetScrollChild
    scroll.SetScrollChild = function(self, child)
        self._scrollChild = child
        if origSetChild then origSetChild(self, child) end
        if child and child.SetFrameLevel then UI.Level(child, self, 1) end
        self:SyncBar()
    end
    local origSetV = scroll.SetVerticalScroll
    scroll.SetVerticalScroll = function(self, value)
        if origSetV then origSetV(self, value) end
        self:SyncBar()
        if onVerticalScroll then onVerticalScroll(self, value) end
    end
    local origSetSize = scroll.SetSize
    scroll.SetSize = function(self, w, h)
        well:SetSize(w + 20, h + pt + pb)
        if origSetSize then origSetSize(self, w, h) end
        self:SyncBar()
    end
    local origShow, origHide, origSetShown = scroll.Show, scroll.Hide, scroll.SetShown
    scroll.Show = function(self) well:Show(); if origShow then origShow(self) end end
    scroll.Hide = function(self) if origHide then origHide(self) end; well:Hide() end
    scroll.SetShown = function(self, v) well:SetShown(v); if origSetShown then origSetShown(self, v) end end
    return scroll, sb, well
end
function UI.CheckBox(parent, labelText, x, y, get, set, labelWidth)
    local box = CreateFrame("CheckButton", nil, parent)
    box:SetSize(16, 16); box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 3)
    UI.Fill(box, "BACKGROUND", C.well, 0):SetAllPoints(box)
    local border = UI.Border(box, C.border, 1, "BORDER", 0)
    local tick = UI.Fill(box, "OVERLAY", C.accentBright)
    tick:SetPoint("TOPLEFT", 3, -3); tick:SetPoint("BOTTOMRIGHT", -3, 3); tick:Hide()
    local text = PCS.UIFont(box, labelText, 11)
    text:SetPoint("LEFT", box, "RIGHT", 7, 0)
    if labelWidth then text:SetWidth(labelWidth); text:SetWordWrap(false) end
    box.label = text
    local origSetChecked = box.SetChecked
    box.SetChecked = function(self, v) if origSetChecked then origSetChecked(self, v) end; tick:SetShown(v == true) end
    local function Paint() tick:SetColorTexture(unpack(C.accentBright)); border:SetColor(box.hovered and C.accentBright or C.border) end
    box:SetScript("OnEnter", function() box.hovered = true; Paint() end)
    box:SetScript("OnLeave", function() box.hovered = false; Paint() end)
    box:SetScript("OnClick", function(self)
        local c = self:GetChecked() == true
        tick:SetShown(c)
        set(c); PCS.RefreshUI()
    end)
    UI.OnTheme(Paint); Paint()
    box.get = get
    if parent.checks then parent.checks[#parent.checks + 1] = box end
    return box
end
function UI.StyleEditBox(parent, width, height, fontSize)
    local well = CreateFrame("Frame", nil, parent)
    well:SetSize(width, height or 24)
    UI.Fill(well, "BACKGROUND", C.well, 0):SetAllPoints(well)
    local border = UI.Border(well, C.hairline, 1, "BORDER", 0)
    local edit = CreateFrame("EditBox", nil, well)
    edit:SetPoint("TOPLEFT", well, "TOPLEFT", 6, -2); edit:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -6, 2)
    edit:SetAutoFocus(false)
    edit:SetFont(fontPath, fontSize or 11, ""); edit:SetTextColor(unpack(C.text))
    local function PaintWell() border:SetColor(edit.hasFocus and C.accentBright or C.hairline) end
    edit:SetScript("OnEditFocusGained", function() edit.hasFocus = true; PaintWell() end)
    edit:SetScript("OnEditFocusLost", function() edit.hasFocus = false; PaintWell() end)
    UI.OnTheme(PaintWell)
    edit.well = well
    return edit, well
end

local function Font(parent, text, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local path = PCS.Read(GameFontNormal and GameFontNormal.GetFont, GameFontNormal)
    if type(path) ~= "string" or path == "" then path = fontPath end
    if not fs:SetFont(path, size or 11, "") then fs:SetFont(fontPath, size or 11, "") end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.85) end
    fs:SetTextColor(unpack(C.text))
    fs:SetText(text or "")
    return fs
end

local PANEL_R, PANEL_G, PANEL_B = C.hull[1], C.hull[2], C.hull[3]
local LIVE_MUTED = C.muted

local function Panel(frame, alpha, liveOrOpts)
    local opts = type(liveOrOpts) == "table" and liveOrOpts or (liveOrOpts == true and { crown = true, corners = true, tickW = 6, tickH = 4 } or {})
    frame.bg = UI.Fill(frame, "BACKGROUND", { PANEL_R, PANEL_G, PANEL_B, alpha }, 0)
    frame.bg:SetAllPoints(frame)
    UI.Border(frame, C.black, 1, "BORDER", 0, 0)
    frame.innerBorder = UI.Border(frame, C.border, 1, "BORDER", 1, 1)
    if opts.crown ~= false then
        frame.topStripe = UI.Fill(frame, "OVERLAY", C.accent)
        frame.topStripe:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
        frame.topStripe:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
        frame.topStripe:SetHeight(2)
    end
    if opts.corners then
        frame.cornerTicks = UI.CornerTicks(frame, C.accentDim, opts.tickW or 7, opts.tickH or 5, 1, 2, 10)
    end
    if opts.headerH then
        local hdr = UI.Fill(frame, "BACKGROUND", C.chrome, 1)
        hdr:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -4); hdr:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -4); hdr:SetHeight(opts.headerH)
        local line = UI.Fill(frame, "BORDER", C.hairline, 2)
        line:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -(4 + opts.headerH)); line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -(4 + opts.headerH)); line:SetHeight(1)
        frame.headerBg = hdr
        if opts.emblem ~= false then
            if opts.headerH >= 34 then
                local size = math_min(26, opts.headerH - 8)
                local sock = CreateFrame("Frame", nil, frame)
                sock:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -(4 + math_floor((opts.headerH - size) / 2)))
                sock:SetSize(size, size)
                UI.Level(sock, frame, 4)
                UI.Fill(sock, "BACKGROUND", C.black):SetAllPoints(sock)
                sock.border = UI.Border(sock, C.accentDim, 1, "BORDER", 0)
                local tex = sock:CreateTexture(nil, "ARTWORK")
                tex:SetPoint("TOPLEFT", sock, "TOPLEFT", 1, -1)
                tex:SetPoint("BOTTOMRIGHT", sock, "BOTTOMRIGHT", -1, 1)
                tex:SetTexture("Interface\\AddOns\\PersonalCombatStats\\Icon")
                if tex.SetTexCoord then tex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
                frame.headerIcon = sock
            else
                local emblemH = math_min(16, math_max(10, opts.headerH - 16))
                local emblem = UI.Fill(frame, "BORDER", C.accent, 3)
                emblem:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -(4 + math_floor((opts.headerH - emblemH) / 2)))
                emblem:SetSize(3, emblemH)
                frame.emblem = emblem
            end
        end
    end
    if opts.bandY and opts.bandH then
        local band = UI.Fill(frame, "BACKGROUND", C.surface, 1)
        band:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, opts.bandY); band:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, opts.bandY); band:SetHeight(opts.bandH)
        local bot = UI.Fill(frame, "BORDER", C.hairline, 2)
        bot:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, opts.bandY - opts.bandH); bot:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, opts.bandY - opts.bandH); bot:SetHeight(1)
        frame.bandBg = band
    end
    if opts.footerH then
        local ftr = UI.Fill(frame, "BACKGROUND", C.chrome, 1)
        ftr:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2); ftr:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2); ftr:SetHeight(opts.footerH)
        local fLine = UI.Fill(frame, "BORDER", C.hairline, 2)
        fLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2 + opts.footerH); fLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2 + opts.footerH); fLine:SetHeight(1)
        frame.footerBg = ftr
    end
    UI.OnTheme(function()
        if frame.topStripe then frame.topStripe:SetColorTexture(unpack(C.accent)) end
        if frame.cornerTicks then frame.cornerTicks:SetColor(C.accentDim) end
        if frame.emblem then frame.emblem:SetColorTexture(unpack(C.accent)) end
        if frame.headerIcon then frame.headerIcon.border:SetColor(C.accentDim) end
    end)
end

local function Button(parent, label, width, click, styleOrLive)
    local isLive = styleOrLive == true
    local style = type(styleOrLive) == "string" and styleOrLive or "default"
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, isLive and 19 or 20)
    button.enabled = true; button.uiStyle = style
    local bg = UI.Fill(button, "BACKGROUND", C.btn); bg:SetAllPoints(button)
    button.bg = bg
    local border = UI.Border(button, C.hairline, 1, "BORDER", 0)
    local sheen = UI.Fill(button, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1); sheen:SetHeight(1)
    local accentBar = UI.Fill(button, "OVERLAY", C.accentBright)
    accentBar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1); accentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1); accentBar:SetWidth(2); accentBar:Hide()
    local text = Font(button, label, 10)
    text:SetPoint("CENTER", button, "CENTER", 0, 0); text:SetJustifyH("CENTER")
    button.label = text
    button.border, button.sheen, button.accentBar = border, sheen, accentBar

    local function PlaceAccentBar(st)
        accentBar:ClearAllPoints()
        if st == "tab" then
            accentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
            accentBar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
            accentBar:SetHeight(2)
        else
            accentBar:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
            accentBar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 1, 1)
            accentBar:SetWidth(2)
        end
    end
    function button:PaintState()
        local hov, down, on = self.hovered == true, self.pressed == true, self.active == true
        local st = self.uiStyle or "default"
        if self.enabled == false then
            bg:SetColorTexture(unpack(C.chrome))
            border:SetColor(C.hairline); accentBar:Hide()
            text:SetTextColor(unpack(C.dim))
            return
        end
        if self.semanticRGB then
            local r, g, b = self.semanticRGB[1], self.semanticRGB[2], self.semanticRGB[3]
            if on then
                bg:SetColorTexture(0.03 + r * (hov and 0.20 or 0.14), 0.035 + g * (hov and 0.20 or 0.14), 0.045 + b * (hov and 0.20 or 0.14), 1)
                border:SetColor({ r * 0.68 + 0.08, g * 0.68 + 0.08, b * 0.68 + 0.08, 0.95 })
                accentBar:SetColorTexture(r, g, b, 1); accentBar:Show(); text:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(down and C.btnDown or (hov and C.cardHover or C.btn)))
                border:SetColor(hov and C.border or C.hairline)
                accentBar:SetColorTexture(r * 0.45, g * 0.45, b * 0.45, 0.85); accentBar:Show()
                text:SetTextColor(unpack(hov and C.text or C.muted))
            end
        elseif st == "close" then
            bg:SetColorTexture(unpack(down and C.btnDown or (hov and C.closeHover or C.btn)))
            border:SetColor(hov and C.closeBorder or C.hairline); accentBar:Hide()
            text:SetTextColor(unpack(hov and { 1, 1, 1, 1 } or C.btnText))
        elseif st == "accent" then
            bg:SetColorTexture(unpack(down and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            border:SetColor(hov and C.accentBright or C.accentSoft); accentBar:Hide()
            text:SetTextColor(1, 1, 1, 1)
        elseif st == "tab" then
            if on then
                bg:SetColorTexture(unpack(hov and C.cardHover or C.surface))
                border:SetColor(C.border); accentBar:SetColorTexture(unpack(C.accentBright)); accentBar:Show()
                text:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(hov and C.btnHover or { C.hull[1], C.hull[2], C.hull[3], 0.65 }))
                border:SetColor(hov and C.border or C.hairline); accentBar:Hide()
                text:SetTextColor(unpack(hov and C.text or C.muted))
            end
        else
            if on then
                bg:SetColorTexture(unpack(down and C.accentBtnDn or (hov and C.accentBtnHov or C.accentPill)))
                border:SetColor(hov and C.accentBright or C.accentSoft)
                accentBar:SetColorTexture(unpack(C.accentBright)); accentBar:Show(); text:SetTextColor(unpack(C.text))
            else
                bg:SetColorTexture(unpack(down and C.btnDown or (hov and C.btnHover or C.btn)))
                border:SetColor(hov and C.accentDim or C.hairline); accentBar:Hide()
                text:SetTextColor(unpack(hov and C.text or C.btnText))
            end
        end
    end
    function button:SetUIStyle(st) self.uiStyle = st or "default"; PlaceAccentBar(self.uiStyle); self:PaintState() end
    function button:SetSemanticColor(rgb, selected)
        self.semanticRGB = rgb; self.active = selected == true; PlaceAccentBar("default"); self:PaintState()
    end
    local origSetEnabled = button.SetEnabled
    function button:SetEnabled(v)
        self.enabled = v ~= false
        if origSetEnabled then origSetEnabled(self, self.enabled) end
        self:PaintState()
    end
    button:SetScript("OnEnter", function(self) self.hovered = true; self:PaintState() end)
    button:SetScript("OnLeave", function(self) self.hovered = false; self.pressed = false; self:PaintState() end)
    button:SetScript("OnMouseDown", function(self) self.pressed = true; self:PaintState() end)
    button:SetScript("OnMouseUp", function(self) self.pressed = false; self:PaintState() end)
    button:SetScript("OnClick", click)
    UI.OnTheme(function() button:PaintState() end); button:PaintState()
    return button
end

function PCS.RequestReset()
    if not PCS.resetConfirmation then
        local frame = CreateFrame("Frame","PersonalCombatStatsResetConfirmation",UIParent)
        PCS.resetConfirmation = frame
        frame:SetSize(376,162); frame:SetPoint("CENTER",UIParent,"CENTER",0,0)
        frame:SetFrameStrata("FULLSCREEN_DIALOG"); frame:SetClampedToScreen(true)
        frame:EnableMouse(true); Panel(frame,0.98,{crown=true,corners=true,headerH=36,footerH=44})
        Font(frame,"RESET LIVE STATS?",14):SetPoint("TOPLEFT",frame,"TOPLEFT",24,-14)
        local message = Font(frame,"Save this session to Reset History, then restart the live stats and tracking clock? Cumulative and level records, row order and settings will be kept.",10.5)
        message:SetTextColor(unpack(C.muted))
        message:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-50)
        message:SetWidth(344); message:SetJustifyH("LEFT"); message:SetWordWrap(true)
        frame.confirm = Button(frame,"Reset stats",115,function()
            if not frame:IsShown() then return end
            frame:Hide(); PCS.Reset()
        end,"accent")
        frame.confirm:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",16,13)
        frame.cancel = Button(frame,"Cancel",90,function() frame:Hide() end)
        frame.cancel:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-16,13)
        if type(UISpecialFrames)=="table" then table.insert(UISpecialFrames,"PersonalCombatStatsResetConfirmation") end
    end
    PCS.resetConfirmation:Show()
end

function PCS.ShowReport(text,title)
    if not PCS.report then
        local frame = CreateFrame("Frame", "PersonalCombatStatsReport", UIParent)
        PCS.report = frame
        frame:SetSize(660,466); frame:SetPoint("CENTER", UIParent, "CENTER", 0,0)
        frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true)
        frame:EnableMouse(true); Panel(frame,0.99,{crown=true,corners=true,headerH=38,footerH=42})
        frame.reportTitle=Font(frame,"NATIVE EVENT REPORT",14)
        frame.reportTitle:SetPoint("TOPLEFT",frame,"TOPLEFT",24,-14)
        Button(frame,"X",24,function() frame:Hide() end,"close"):SetPoint("TOPRIGHT",frame,"TOPRIGHT",-12,-12)
        local hint = Font(frame,"Press Ctrl+C to copy, then paste the report into our chat.",10.5)
        hint:SetTextColor(unpack(C.muted)); hint:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",16,16)
        local codeWell=CreateFrame("Frame",nil,frame)
        codeWell:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-50); codeWell:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-16,48)
        UI.Level(codeWell,frame,1)
        codeWell.bg=UI.Fill(codeWell,"BACKGROUND",C.well); codeWell.bg:SetAllPoints()
        codeWell.outer=UI.Border(codeWell,C.black,1,"BORDER",0)
        codeWell.border=UI.Border(codeWell,C.border,1,"ARTWORK",1)
        codeWell:EnableMouse(true)
        local scroll = CreateFrame("ScrollFrame",nil,codeWell)
        scroll:SetPoint("TOPLEFT",codeWell,"TOPLEFT",6,-6); scroll:SetPoint("BOTTOMRIGHT",codeWell,"BOTTOMRIGHT",-18,6)
        UI.Level(scroll,codeWell,2)
        if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
        scroll:EnableMouse(true)
        local scrollRange = 0
        local sb = UI.ScrollBar(codeWell,"VERTICAL",8,340,function(_,value)
            if scroll.SetVerticalScroll then scroll:SetVerticalScroll(value) end
        end)
        sb:SetPoint("TOPRIGHT",codeWell,"TOPRIGHT",-5,-6); sb:SetPoint("BOTTOMRIGHT",codeWell,"BOTTOMRIGHT",-5,6)
        UI.Level(sb,codeWell,4)
        local edit = CreateFrame("EditBox",nil,scroll)
        UI.Level(edit,scroll,1)
        local path = PCS.Read(GameFontNormal and GameFontNormal.GetFont, GameFontNormal)
        if type(path) ~= "string" or path == "" then path = fontPath end
        if not edit:SetFont(path,11,"") then edit:SetFont(fontPath,11,"") end
        edit:SetTextColor(unpack(C.text))
        edit:SetWidth(596); edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetMaxLetters(0)
        local function PaintWell() codeWell.border:SetColor(edit.hasFocus and C.accentBright or C.border) end
        UI.OnTheme(PaintWell)
        local function SyncScroll()
            local viewH = PCS.Read(scroll.GetHeight,scroll) or 340
            local editH = PCS.Read(edit.GetHeight,edit) or 340
            scrollRange = math_max(0,editH-viewH)
            sb:SetMinMaxValues(0,scrollRange); sb:SetValue(math_min(sb:GetValue(),scrollRange))
            sb:UpdateThumb(viewH,editH); sb:SetShown(scrollRange>1)
        end
        frame.SyncScroll = SyncScroll
        local function Wheel(_,delta) sb:SetValue(math_max(0,math_min(scrollRange,sb:GetValue()-delta*45))) end
        for _,target in ipairs({codeWell,scroll,sb}) do target:EnableMouseWheel(true); target:SetScript("OnMouseWheel",Wheel) end
        codeWell:SetScript("OnMouseDown",function() edit:SetFocus() end)
        scroll:SetScript("OnMouseDown",function() edit:SetFocus() end)
        edit:SetScript("OnEditFocusGained",function(self) self.hasFocus=true; PaintWell() end)
        edit:SetScript("OnEditFocusLost",function(self) self.hasFocus=false; PaintWell() end)
        edit:SetScript("OnEscapePressed",function() frame:Hide() end)
        edit:SetScript("OnTextChanged",function() SyncScroll() end)
        scroll:SetScrollChild(edit)
        frame.codeWell,frame.scroll,frame.scrollbar,frame.edit = codeWell,scroll,sb,edit
        UISpecialFrames[#UISpecialFrames+1] = "PersonalCombatStatsReport"
    end
    local frame = PCS.report
    local lines = 0
    for line in (text.."\n"):gmatch("(.-)\n") do
        -- Leave room for wrapped event fields as well as explicit newlines.
        lines = lines+math.max(1,math.ceil(#line/50))
    end
    frame.reportTitle:SetText((title or "Native Event Report"):upper())
    frame.edit:SetHeight(math.max(365,(lines+2)*15))
    frame.edit:SetText(text)
    if frame.SyncScroll then frame.SyncScroll() end
    frame:Show(); frame.edit:SetFocus(); frame.edit:HighlightText()
end

local function Put(fs, text)
    if fs.cached ~= text then fs:SetText(text); fs.cached = text end
end

local function Amount(value)
    return PCS.FormatNumber(value)
end

local function TimeUnit(value)
    if value < 1 then
        return PCS.FormatNumber(value,2):gsub("0+$",""):gsub("%.$","")
    end
    return Amount(value)
end

local function Value(id,scope)
    if PCS.rowDefinitions[id] and PCS.rowDefinitions[id].catalog then return PCS.CatalogValue(id,scope) end
    local totals=scope and scope.totals or PCS.db.totals
    local stats=scope and scope.stats or PCS.stats
    local life=scope and scope.life or PCS.life
    if PCS.moneyRows[id] then
        local value
        if id=="goldEarned" then value=PCS.DisplayGoldEarned(scope)
        else value=PCS.DisplayMoneyValue(id,scope and scope.money,scope and (scope.id~=nil or scope.ended~=nil)) end
        return PCS.FormatGold(value,PCS.db.expandedGold[id]),value
    end
    if id=="healthPer5" or id=="manaPer5" then
        local regen=scope and scope.regeneration or PCS.regeneration
        return PCS.FormatNumber(regen[id].value,1),regen[id].value
    end
    if id=="xpPerHour" then
        local value=PCS.ExperiencePerHour(scope and scope.xpRate)
        return Amount(value),value
    end
    if id=="timeToLevel" then
        local seconds
        if scope then seconds=scope.timeToLevel else seconds=PCS.TimeToNextLevel() end
        if seconds == nil then return "--" end
        if not PCS.db.expandedTimeToLevel then
            if seconds > 3600 then return TimeUnit(seconds/3600).." Hrs",seconds end
            return TimeUnit(seconds/60).." Min",seconds
        end
        return TimeUnit(seconds/60).." Min / "..TimeUnit(seconds/3600).." Hrs",seconds
    end
    if id == "distance" then
        return PCS.FormatDistance(totals.distance),totals.distance
    end
    if totals[id] ~= nil then return Amount(totals[id]),totals[id] end
    if id == "spellsCast" then return Amount(scope and scope.spellsCast or PCS.db.spellsCast),scope and scope.spellsCast or PCS.db.spellsCast end
    if id == "kills" or id == "deaths" then return Amount(life[id]),life[id] end
    if id == "hit" or id == "spellhit" then
        local rates = stats[id == "hit" and "physical" or "magic"]
        local value = PCS.HitRate(rates)
        local percent = value and string.format("%.1f", value):gsub("%.0$", "").."%" or "--"
        return percent.." / "..Amount(rates.landed).." / "..Amount(rates.attempts-rates.landed),value
    elseif id == "crit" or id == "spellcrit" then
        local rates = stats[id == "crit" and "physical" or "magic"]
        local value = PCS.CritRate(rates)
        local percent = value and string.format("%.1f", value):gsub("%.0$", "").."%" or "--"
        return percent.." / "..Amount(rates.crits),value
    end
    return Amount(stats[id]),stats[id]
end

local function Detail(id)
    if PCS.rowDefinitions[id] and PCS.rowDefinitions[id].catalog then return PCS.CatalogDetail(id) end
    local s = PCS.stats
    if PCS.moneyRows[id] then return PCS.MoneyDetail(id) end
    if id=="healthPer5" or id=="manaPer5" then
        return PCS.RegenerationDetail(id)
    end
    if id=="timeToLevel" then
        local seconds,remaining,rate = PCS.TimeToNextLevel()
        if seconds == nil then return remaining end
        return string.format("%s XP remaining at %s XP/hour: %s minutes / %s hours.",
            Amount(remaining),PCS.FormatNumber(rate,2),PCS.FormatNumber(seconds/60,2),PCS.FormatNumber(seconds/3600,4))
    end
    if id=="xpPerHour" then
        local state=PCS.db.xpRate
        return string.format("Last rate sample: %s XP / %s seconds online = %s XP/hour. Updates after kills and XP gains.",
            Amount(state.sampleXP),PCS.FormatNumber(math.max(1,state.sampleElapsed),1),Amount(PCS.ExperiencePerHour()))
    end
    if id == "distance" then return PCS.DistanceDetail() end
    if PCS.db.totals[id] ~= nil then
        local detail = (id=="manaSpent" and "Recorded total since Reset: " or "Exact total since Reset: ")..Amount(PCS.db.totals[id])
        if id == "healthRestored" then detail = detail..". Source: "..(PCS.healProvider or "initializing")..
            string.format(". Public heal events: %s, solo self-context matches: %s.",Amount(PCS.totalCoverage.healthEvents),Amount(PCS.totalCoverage.selfEvents)) end
        if id=="manaSpent" or id=="manaRestored" then
            local coverage=PCS.resourceCoverage
            detail=detail..string.format(". Public pool reads: %s, hidden/unavailable: %s, readable cast costs: %s, energize events: %s.",
                Amount(coverage.poolReads),Amount(coverage.poolGaps),Amount(coverage.costs),Amount(coverage.energizes))
            if id=="manaSpent" then detail=detail.." Unreadable cost events: "..Amount(coverage.costGaps)..". Pool-read counts describe source availability, not missed spells." end
        end
        if id=="damageDone" or id=="damageTaken" or id=="healthRestored" then
            detail=detail..". Post-combat check: "..(PCS.verificationStatus or "Starting")
        end
        return detail
    end
    if id == "spellsCast" then return "Exact casts since Reset: "..Amount(PCS.db.spellsCast) end
    if id == "kills" or id == "deaths" then return "Exact count: "..Amount(PCS.life[id]) end
    if id == "hit" or id == "spellhit" then
        local rates = s[id == "hit" and "physical" or "magic"]
        return string.format("%s landed / %s misses or avoided / %s attempts", Amount(rates.landed),Amount(rates.attempts-rates.landed),Amount(rates.attempts))
    end
    if id == "crit" or id == "spellcrit" then
        local rates = s[id == "crit" and "physical" or "magic"]
        return string.format("%s crits / %s readable damage outcomes", Amount(rates.crits),Amount(rates.known))
    end
    if s[id] then return "Exact value: "..Amount(s[id]) end
    return "No positive damage recorded yet."
end

PCS.UIFont,PCS.UIPanel,PCS.UIButton,PCS.PutUI=Font,Panel,Button,Put
PCS.RowName,PCS.StatValue=RowName,Value

local function TooltipKey(row)
    if row.scope then return Value(row.def.id,row.scope) end
    return Detail(row.def.id).."\n"..(PCS.RegenerationAvailabilityReason(row.def.id) or "")
end

local function FillRowTooltip(row)
    local def,id=row.def,row.def.id
    if GameTooltip.ClearLines then GameTooltip:ClearLines() end
    GameTooltip:SetText(RowName(def),1,0.82,0)
    if row.scope then
        local scopeLabel=row.scope.level and ("Level "..row.scope.level) or "Cumulative"
        GameTooltip:AddLine(scopeLabel..": "..Value(id,row.scope),1,1,1,true)
        if row.scope.partialStats then GameTooltip:AddLine("Tracking began partway through this level.",.72,.72,.72,true) end
        if id=="distance" then GameTooltip:AddLine(PCS.DistanceDetail(row.scope),.65,.85,1,true)
        elseif id=="goldEarned" and PCS.db.excludeUncategorizedIncome then
            GameTooltip:AddLine(PCS.MoneyDetail(id,row.scope),.65,.85,1,true)
        elseif def.catalog then GameTooltip:AddLine(PCS.CatalogDetail(id,row.scope),.65,.85,1,true) end
        local reason=PCS.HistoryDesyncReason(row.scope,id)
        if reason then
            local r,g,b=PCS.DesyncTextColor(reason)
            GameTooltip:AddLine(reason,r,g,b,true)
        end
        GameTooltip:Show()
        if def.liveValue then row.tooltipKey=TooltipKey(row) end
        return
    end
    GameTooltip:AddLine(def.help,1,1,1,true)
    local availability=PCS.RegenerationAvailabilityReason(id)
    if availability then
        GameTooltip:AddLine("Temporarily unavailable: "..availability.." This live reading recovers automatically and does not require a session reset.",0.72,0.72,0.72,true)
    end
    local desync=PCS.RowDesyncReason(id)
    if desync then
        local r,g,b=PCS.DesyncTextColor(desync)
        local pending=PCS.VerificationPending and PCS.VerificationPending(id)
        GameTooltip:AddLine((pending and "Pending Verification: " or "Desynced: ")..desync,r,g,b,true)
    end
    GameTooltip:AddLine(Detail(id),0.65,0.85,1,true)
    GameTooltip:Show()
    if def.liveValue then row.tooltipKey=TooltipKey(row) end
end

function PCS.ApplyPosition()
    if not PCS.window then return end
    local db = PCS.db
    PCS.window:ClearAllPoints()
    PCS.window:SetPoint(db.point, UIParent, db.relativePoint, db.x, db.y)
end

function PCS.SetLiveScale(scale)
    local db = PCS.db
    if math.abs(db.scale-scale)<1e-6 then return end
    local drag = PCS.window and PCS.window.scaleDrag
    -- Offsets are saved in frame units. Preserve the anchor in UIParent units.
    if drag then
        db.point,db.relativePoint = "TOPLEFT","TOPLEFT"
        db.x,db.y = drag.left/scale,drag.top/scale
    else
        local ratio = db.scale/scale
        db.x,db.y = db.x*ratio,db.y*ratio
    end
    db.scale = scale
    PCS.RefreshUI()
end

local function LiveCursor()
    local ok,x,y = pcall(GetCursorPosition)
    local scale = PCS.Read(UIParent.GetEffectiveScale,UIParent)
    if ok and PCS.Number(x) and PCS.Number(y) and PCS.Number(scale) and scale>0 then return x/scale,y/scale end
end

local function CreateLiveScaleGrip(frame)
    local grip = UI.ResizeGrip(frame, 14, 2)
    frame.scaleGrip = grip
    grip:RegisterForDrag("LeftButton")
    local low,high,step = unpack(PCS.liveScaleRange)
    local function UpdateScale()
        local drag = frame.scaleDrag
        if not drag then return end
        local x,y = LiveCursor()
        if not x then return end
        -- Project movement onto the starting diagonal for uniform scaling.
        local width,height = drag.width,drag.height
        local change = ((x-drag.x)*width+(drag.y-y)*height)/(width*width+height*height)
        local scale = math.floor((drag.scale+change)/step+0.5)*step
        PCS.SetLiveScale(math.max(low,math.min(drag.limit,scale)))
    end
    local function ClearDrag()
        if not frame.scaleDrag then return end
        frame.scaleDrag = nil
        grip:SetScript("OnUpdate",nil)
    end
    grip:SetScript("OnDragStart",function()
        if PCS.db.locked or frame.scaleDrag then return end
        local x,y = LiveCursor()
        local left,top = PCS.Read(frame.GetLeft,frame),PCS.Read(frame.GetTop,frame)
        local width,height = frame:GetWidth(),frame:GetHeight()
        local rootWidth,rootHeight = UIParent:GetWidth(),UIParent:GetHeight()
        if not x or not PCS.Number(left) or not PCS.Number(top) or
            not PCS.Number(width) or not PCS.Number(height) or width<=0 or height<=0 or
            not PCS.Number(rootWidth) or not PCS.Number(rootHeight) then return end
        local scale = PCS.db.scale
        local rootLeft,rootTop = PCS.Read(UIParent.GetLeft,UIParent),PCS.Read(UIParent.GetTop,UIParent)
        left = left*scale-(PCS.Number(rootLeft) and rootLeft or 0)
        top = top*scale-(PCS.Number(rootTop) and rootTop or rootHeight)
        local fit = math.min(high,(rootWidth-left)/width,(rootHeight+top)/height)
        local limit = math.floor(math.max(scale,fit)/step+1e-6)*step
        frame.scaleDrag = {x=x,y=y,width=width,height=height,scale=scale,left=left,top=top,limit=limit}
        grip:SetScript("OnUpdate",UpdateScale)
    end)
    grip:SetScript("OnDragStop",function() UpdateScale();ClearDrag() end)
    grip:SetScript("OnHide",ClearDrag)
    frame:SetScript("OnHide",ClearDrag)
    grip:SetShown(not PCS.db.locked)
end

local function CreateLiveRow(frame,def)
    local id, name, rowDef = def.id, RowName(def), def
    local row = CreateFrame("Frame", nil, frame.content)
    row.def=rowDef
    if rowDef.liveValue then frame.liveValueRows[#frame.liveValueRows+1]=row end
    row.labelWidth = RowLabelWidth(def)
    row:SetSize(PCS.db.width-36, 20); row:EnableMouse(true)
    row.bg = UI.Fill(row, "BACKGROUND", C.cardHover, 0); row.bg:SetAllPoints(row); row.bg:Hide()
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(15,15); icon:SetPoint("LEFT", row, "LEFT", 2, 0)
    icon:SetTexture(def.iconPath or "Interface\\Icons\\" .. def.icon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local label = Font(row, name, def.counter and 10 or 11)
    row.label = label
    label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    label:SetWidth(row.labelWidth)
    label:SetHeight(16);label:SetWordWrap(false);label:SetJustifyH("LEFT")
    if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
    if label.SetMaxLines then label:SetMaxLines(1) end
    row.value = Font(row, "--", 12)
    row.value:SetPoint("RIGHT", row, "RIGHT", -3, 0)
    row.value:SetWidth(math.max(60,PCS.db.width-row.labelWidth-68)); row.value:SetJustifyH("RIGHT")
    row.value:SetHeight(16);row.value:SetWordWrap(false)
    if row.value.SetNonSpaceWrap then row.value:SetNonSpaceWrap(false) end
    if row.value.SetMaxLines then row.value:SetMaxLines(1) end
    row:SetScript("OnEnter", function(self)
        self.bg:Show()
        if self.scopeUnavailable then return end
        if not GameTooltip or PCS.Read(GameTooltip.IsForbidden, GameTooltip) ~= false then return end
        self.tooltipHovered=true
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        FillRowTooltip(self)
    end)
    row:SetScript("OnMouseUp",function(_,button)
        if button=="LeftButton" then PCS.OpenStatBreakdown(id,row.scope)
        elseif button=="RightButton" and rowDef.catalog and not row.scopeUnavailable then PCS.ShowCatalogReport(id,row.scope) end
    end)
    row:SetScript("OnLeave", function(self) self.bg:Hide(); row.tooltipHovered=false;if GameTooltip then GameTooltip:Hide() end end)
    row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,delta) local maximum=math.max(0,frame.content:GetHeight()-frame.scroll:GetHeight());frame.scroll:SetVerticalScroll(math.max(0,math.min(maximum,frame.scroll:GetVerticalScroll()-delta*42)));PCS.RefreshUI() end)
    frame.rows[id] = row
    return row
end

-- Visibility is session state. The dashboard and /pcs live can open the
-- optional live tracker after login or /reload.
PCS.liveVisible=false
function PCS.SetLiveVisible(value,favoritesOnly)
    if favoritesOnly~=nil then PCS.db.liveFavoritesOnly=favoritesOnly==true end
    PCS.liveVisible=value==true
    PCS.RefreshUI()
end

function PCS.SetLiveScope(scope)
    PCS.db.liveCumulative=scope=="cumulative"
    PCS.db.liveCurrentLevel=scope=="level"
end

function PCS.MoveRow(id, direction)
    if not PCS.Public(id) or type(id) ~= "string" or (direction ~= -1 and direction ~= 1) then return false end
    local order = PCS.db.order
    for i, rowID in ipairs(order) do
        if rowID == id then
            local nextIndex = i+direction
            if nextIndex < 1 or nextIndex > #order then return false end
            order[i], order[nextIndex] = order[nextIndex], order[i]
            PCS.RefreshUI()
            return true
        end
    end
    return false
end

function PCS.ResetRowOrder()
    local order = {}
    for i, id in ipairs(PCS.defaultOrder) do order[i] = id end
    PCS.db.order = order
    PCS.db.categoryOrder={}
    for _,category in ipairs(PCS.categories) do PCS.db.categoryOrder[#PCS.db.categoryOrder+1]=category.id end
    PCS.RefreshUI()
end

function PCS.SetWindowWidth(value)
    if not PCS.Number(value) then return false end
    local width = math.max(PCS.widthMin,math.min(PCS.widthMax,
        math.floor(value/PCS.widthStep+0.5)*PCS.widthStep))
    if PCS.db.width == width then return false end
    PCS.db.width = width
    PCS.RefreshUI()
    return true
end

function PCS.ToggleOptions()
    if PCS.historyWindow and PCS.historyWindow:IsShown() and PCS.historyWindow.tab=="settings" then PCS.historyWindow:Hide();return end
    PCS.OpenHistory("settings")
end

function PCS.RefreshUI()
    local frame, db = PCS.window, PCS.db
    if not frame or frame.refreshing then return end
    frame.refreshing=true
    PCS.RefreshRegeneration()
    PCS.PollHistory()
    PCS.PollCatalog()
    PCS.RefreshMinimap()
    PCS.FeedMark("heartbeat");PCS.FeedMark("core.elapsed");PCS.FeedMark("special");PCS.FeedCommit()
    -- Collection and feed bookkeeping above run even when the live window is
    -- closed. Hidden windows do not need values, desync checks or layout work.
    if not PCS.liveVisible then
        frame:Hide();frame.refreshing=false;PCS.RefreshHistory();return
    end
    if frame.currentScale ~= db.scale then
        frame:SetScale(db.scale)
        frame.currentScale=db.scale
        PCS.ApplyPosition()
    end
    frame.scaleGrip:SetShown(not db.locked)
    if frame.currentAlpha ~= db.alpha then frame.bg:SetColorTexture(PANEL_R, PANEL_G, PANEL_B, db.alpha); frame.currentAlpha=db.alpha end
    local history=PCS.history
    local currentLevel=db.liveCurrentLevel and history and history.activeLevel
    local scope
    if db.liveCurrentLevel then scope=currentLevel and history.levels[currentLevel] or nil
    elseif db.liveCumulative and history then scope=history.cumulative end
    local scoped=db.liveCurrentLevel or db.liveCumulative
    local scopeUnavailable=scoped and not scope
    local start=scope and scope.started or db.trackingStarted
    if frame.startStamp~=start or frame.start24Hour~=db.tracking24Hour or frame.scope~=scope or
        frame.scopeUnavailable~=scopeUnavailable then
        local caption
        if scopeUnavailable then caption="Waiting for saved stats in this view."
        elseif currentLevel then caption=(scope.partialStats and "Partial Level Since " or "Level Started ")..PCS.FormatTimestamp(start)
        elseif scope then caption="Cumulative Since "..PCS.FormatTimestamp(start)
        else caption=PCS.TrackingStartText() end
        Put(frame.trackingStarted,caption)
        frame.startStamp,frame.start24Hour=start,db.tracking24Hour
        local owner=PCS.Read(GameTooltip and GameTooltip.GetOwner,GameTooltip)
        if owner and PCS.Read(owner.GetParent,owner)==frame.content then GameTooltip:Hide() end
        frame.scope,frame.scopeUnavailable=scope,scopeUnavailable
    end
    local favoritesOnly=db.liveFavoritesOnly
    local scrolling=db.scrollingMode and not favoritesOnly and not scoped
    local visibleRows=favoritesOnly and db.favorites or db.rows
    if frame.wasFavorites~=favoritesOnly then frame.scroll:SetVerticalScroll(0) end
    local showStatus=PCS.status~=nil and PCS.status~="Tracking"
    local footer=showStatus and 22 or 16
    local available=math.min(db.liveMaxHeight,math.max(200,UIParent:GetHeight()/db.scale-35))
    local height
    Put(frame.title,favoritesOnly and "Live Favorites" or scrolling and "Personal Stats | Feed" or "Personal Stats")
    Put(frame.favoritesMode.label,favoritesOnly and (db.scrollingMode and not scoped and "Feed" or "All Stats") or "Favorites")
    Put(frame.scopeMode.label,db.liveCurrentLevel and (currentLevel and ("Level "..currentLevel) or "Current Level") or
        db.liveCumulative and "Cumulative" or "Session")
    if scrolling then
        frame.favoritesEmpty:Hide()
        if not frame.wasScrolling then for _,row in pairs(frame.rows) do row:Hide() end end
        height=PCS.RenderFeed(frame,available,footer)
    else
        local totalRows=0
        for _,id in ipairs(db.order) do if visibleRows[id] then totalRows=totalRows+1 end end
        local emptyFavorites=favoritesOnly and totalRows==0
        frame.favoritesEmpty:SetShown(emptyFavorites)
        for _,row in ipairs(frame.feedRows or {}) do row:Hide() end
        if frame.feedEmpty then frame.feedEmpty:Hide() end
        if frame.wasScrolling then frame.scroll:SetVerticalScroll(0) end
        local viewport=math.max(emptyFavorites and 26 or 1,math.min(totalRows*21,available-frame.contentTop-footer))
        height=frame.contentTop+viewport+footer
        if frame.layoutRows~=totalRows or frame.layoutWidth~=db.width or frame.layoutViewport~=viewport or frame.wasScrolling then
            frame.content:SetHeight(math.max(viewport,totalRows*21));frame.content:SetWidth(db.width-36)
            frame.scroll:SetSize(db.width-36,viewport)
            frame.layoutRows,frame.layoutWidth,frame.layoutViewport=totalRows,db.width,viewport
        end
        local maximum=math.max(0,totalRows*21-viewport)
        if frame.scroll:GetVerticalScroll()>maximum then frame.scroll:SetVerticalScroll(maximum) end
        if frame.scroll.ScrollBar then if maximum>0 then frame.scroll.ScrollBar:Show() else frame.scroll.ScrollBar:Hide() end end
        local scrollTop=frame.scroll:GetVerticalScroll()
        local heightUsed = 0
        for _, id in ipairs(db.order) do
            local row = frame.rows[id]
            if visibleRows[id] then
                if heightUsed+21>=scrollTop and heightUsed<=scrollTop+viewport then
                    row=row or CreateLiveRow(frame,PCS.rowDefinitions[id])
                    if row.layoutY~=heightUsed then
                        row:SetPoint("TOPLEFT",frame.content,"TOPLEFT",0,-heightUsed);row.layoutY=heightUsed
                    end
                    row.scope,row.scopeUnavailable=scope,scopeUnavailable
                    row:Show();Put(row.value,scopeUnavailable and "--" or Value(id,scope))
                    local reason
                    if db.showDesyncColor and not scopeUnavailable then
                        if scope then reason=PCS.HistoryDesyncReason(scope,id) else reason=PCS.RowDesyncReason(id) end
                    end
                    local desynced=reason~=nil
                    if row.desynced~=desynced then
                        row.value:SetTextColor(PCS.DesyncTextColor(desynced));row.desynced=desynced
                    end
                elseif row then row:Hide() end
                heightUsed=heightUsed+21
            elseif row then row:Hide() end
        end
    end
    frame.wasScrolling,frame.wasFavorites=scrolling,favoritesOnly
    if frame.currentWidth ~= db.width or frame.currentSchoolLabels ~= db.showSchoolLabels or
        frame.currentIncomeFilter~=db.excludeUncategorizedIncome then
        for _,row in pairs(frame.rows) do
            local def=row.def
            Put(row.label,RowName(def))
            row.labelWidth = RowLabelWidth(def)
            row.label:SetWidth(row.labelWidth)
            row:SetWidth(db.width-36)
            row.value:SetWidth(math.max(60,db.width-row.labelWidth-68))
        end
        frame.status:SetWidth(db.width-20)
        frame.trackingStarted:SetWidth(db.width-20)
        frame.currentSchoolLabels = db.showSchoolLabels
        frame.currentIncomeFilter=db.excludeUncategorizedIncome
    end
    if frame.currentHeight ~= height or frame.currentWidth ~= db.width then
        frame:SetSize(db.width,height)
        frame.currentWidth,frame.currentHeight = db.width,height
    end
    if showStatus then
        Put(frame.status, PCS.status)
        frame.status:SetTextColor(1, 0.7, 0.3)
        frame.status:Show()
    else frame.status:Hide() end
    frame:Show()
    frame.refreshing=false
    PCS.RefreshHistory()
    if PCS.liveVisible and GameTooltip and PCS.Read(GameTooltip.IsForbidden,GameTooltip)==false and PCS.Read(GameTooltip.IsShown,GameTooltip)==true then
        local owner=PCS.Read(GameTooltip.GetOwner,GameTooltip)
        for _,row in ipairs(frame.liveValueRows or {}) do
            if owner==row and row.tooltipHovered and PCS.Read(row.IsShown,row)==true then
                if row.tooltipKey~=TooltipKey(row) then FillRowTooltip(row) end
                break
            end
        end
    end
end

function PCS.CreateUI()
    PCS.SyncTheme()
    local frame = CreateFrame("Frame", "PersonalCombatStatsFrame", UIParent)
    PCS.window = frame
    frame:Hide()
    frame:SetFrameStrata("MEDIUM"); frame:SetClampedToScreen(true)
    frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    Panel(frame, PCS.db.alpha, {crown=true, corners=true, tickW=6, tickH=4})
    frame.title=Font(frame,"Personal Stats",13.5);frame.title:SetPoint("TOPLEFT",frame,"TOPLEFT",10,-10)
    frame.title:SetTextColor(unpack(C.text))
    frame.trackingStarted = Font(frame,PCS.TrackingStartText(),9.5)
    frame.trackingStarted:SetTextColor(unpack(LIVE_MUTED))
    frame.trackingStarted:SetPoint("TOPLEFT",frame,"TOPLEFT",10,-27)
    frame.trackingStarted:SetWidth(PCS.db.width-20); frame.trackingStarted:SetHeight(14)
    frame.trackingStarted:SetJustifyH("LEFT"); frame.trackingStarted:SetWordWrap(false)
    if frame.trackingStarted.SetNonSpaceWrap then frame.trackingStarted:SetNonSpaceWrap(false) end
    if frame.trackingStarted.SetMaxLines then frame.trackingStarted:SetMaxLines(1) end
    frame.close = Button(frame,"×",22,function() PCS.SetLiveVisible(false) end,"close")
    frame.close:SetHeight(19); frame.close:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-9,-7)
    frame.settings = Button(frame,"...",24,function() PCS.ToggleOptions() end,true)
    frame.settings:SetPoint("RIGHT",frame.close,"LEFT",-5,0)
    frame.reset = Button(frame, "Reset", 42, PCS.RequestReset,true)
    frame.reset:SetPoint("RIGHT",frame.settings,"LEFT",-5,0)
    frame.history = Button(frame,"History",54,function() PCS.ToggleHistory() end,true)
    frame.history:SetPoint("RIGHT",frame.reset,"LEFT",-5,0)
    frame.favoritesMode=Button(frame,"Favorites",68,function()
        PCS.SetLiveVisible(true,not PCS.db.liveFavoritesOnly)
    end,true)
    frame.favoritesMode:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-9,-43)
    frame.scopeMode=Button(frame,"Session",96,function(_,button)
        if button=="RightButton" then PCS.SetLiveScope("session")
        else PCS.SetLiveScope(PCS.db.liveCumulative and "level" or "cumulative") end
        PCS.RefreshUI()
    end,true)
    frame.scopeMode:SetPoint("TOPLEFT",frame,"TOPLEFT",9,-43)
    frame.scopeMode:RegisterForClicks("LeftButtonUp","RightButtonUp")
    frame.scopeMode:SetScript("OnEnter",function(self)
        self.hovered = true; self:PaintState()
        if not GameTooltip or PCS.Read(GameTooltip.IsForbidden,GameTooltip)~=false then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Live Tracker Scope",1,.82,0)
        GameTooltip:AddLine("Click to switch between Cumulative and Current Level. Right-click for the current session.",1,1,1,true)
        GameTooltip:Show()
    end)
    frame.scopeMode:SetScript("OnLeave",function(self)
        self.hovered = false; self.pressed = false; self:PaintState()
        if GameTooltip then GameTooltip:Hide() end
    end)
    frame:SetScript("OnDragStart", function(self) if not PCS.db.locked then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, relativeTo, relativePoint, x, y = self:GetPoint(1)
        if (relativeTo == UIParent or relativeTo == nil) and type(point) == "string" and
            type(relativePoint) == "string" and PCS.Number(x) and PCS.Number(y) then
            PCS.db.point, PCS.db.relativePoint, PCS.db.x, PCS.db.y = point, relativePoint, x, y
        end
    end)
    frame.contentTop=71
    local rule = UI.Fill(frame, "BORDER", C.hairline)
    rule:SetPoint("TOPLEFT",frame,"TOPLEFT",9,-65)
    rule:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-9,-65)
    rule:SetHeight(1)
    local scroll, _, well = UI.ScrollWell(frame, PCS.db.width-36, 450, nil, 4, 4)
    well:SetPoint("TOPLEFT",frame,"TOPLEFT",8,-(frame.contentTop-4))
    frame.scroll = scroll
    frame.content=CreateFrame("Frame",nil,frame.scroll);frame.content:SetSize(PCS.db.width-36,1)
    frame.favoritesEmpty=Font(frame.content,"No favorites yet. Add stats in Personal Stats.",10)
    frame.favoritesEmpty:SetPoint("TOPLEFT",frame.content,"TOPLEFT",4,-5)
    frame.favoritesEmpty:SetTextColor(unpack(LIVE_MUTED))
    frame.favoritesEmpty:Hide()
    frame.scroll:SetScrollChild(frame.content);frame.scroll:EnableMouseWheel(true)
    frame.scroll:SetScript("OnMouseWheel",function(self,delta)
        local maximum=math.max(0,frame.content:GetHeight()-self:GetHeight())
        self:SetVerticalScroll(math.max(0,math.min(maximum,self:GetVerticalScroll()-delta*42)))
        PCS.RefreshUI()
    end)
    frame.rows,frame.liveValueRows = {},{}
    frame.status = Font(frame, "", 10)
    frame.status:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 7)
    frame.status:SetWidth(PCS.db.width-20); frame.status:SetJustifyH("LEFT")
    CreateLiveScaleGrip(frame)
    PCS.ApplyPosition()
    PCS.RefreshUI()
end
