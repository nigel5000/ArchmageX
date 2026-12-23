local _, _AMX = ...; local TCS = _AMX and _AMX.Module and _AMX.Module("TargetCombatStats") or _AMX
TCS.version = "0.4.15"
local ICON = "Interface\\Icons\\"
local unpack = unpack or table.unpack
local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local DEFAULT_ACCENT = {r = 0.910, g = 0.129, b = 0.153}
local C = {
    black = {0, 0, 0, 1}, hull = {0.024, 0.028, 0.036, 1.00}, chrome = {0.043, 0.048, 0.060, 1},
    card = {0.050, 0.056, 0.070, 0.96}, cardAlt = {0.041, 0.046, 0.058, 0.96},
    rowEven = {0.038, 0.043, 0.055, 0.55}, rowOdd = {0.026, 0.030, 0.039, 0.35},
    rowHover = {0.074, 0.082, 0.100, 0.85}, well = {0.017, 0.020, 0.026, 0.99},
    border = {0.165, 0.182, 0.218, 0.95}, hairline = {0.105, 0.116, 0.142, 0.88},
    btn = {0.068, 0.075, 0.092, 1}, btnHov = {0.128, 0.116, 0.136, 1}, btnDn = {0.048, 0.053, 0.066, 1},
    closeHov = {0.720, 0.110, 0.140, 1}, closeBorder = {1, 0.320, 0.350, 1},
    accent = {0.910, 0.129, 0.153, 1}, accentBright = {1, 0.294, 0.318, 1},
    accentSoft = {0.786, 0.146, 0.165, 0.92}, accentDim = {0.546, 0.095, 0.115, 0.82},
    accentPill = {0.165, 0.051, 0.063, 1}, accentBtn = {0.235, 0.063, 0.078, 1},
    accentBtnHov = {0.365, 0.090, 0.110, 1}, accentBtnDn = {0.157, 0.043, 0.055, 1},
    text = {0.945, 0.957, 0.973, 1}, btnText = {0.860, 0.890, 0.930, 1},
    muted = {0.565, 0.605, 0.665, 1}, sheen = {1, 1, 1, 0.04},
}
local UI = {C = C}
TCS.UI = UI
local themeHooks, syncedTheme = {}, false
function UI.OnTheme(fn) if type(fn) == "function" then themeHooks[#themeHooks + 1] = fn end end
function TCS.RefreshTheme()
    local r, g, b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t) == "table" and type(t.r) == "number" and type(t.g) == "number" and type(t.b) == "number" then
            r, g, b = t.r, t.g, t.b
        end
    end
    local br, bg, bb = math.min(1, r * 1.12 + 0.16), math.min(1, g * 1.12 + 0.16), math.min(1, b * 1.12 + 0.16)
    C.accent[1], C.accent[2], C.accent[3] = r, g, b
    C.accentBright[1], C.accentBright[2], C.accentBright[3] = br, bg, bb
    C.accentSoft[1], C.accentSoft[2], C.accentSoft[3] = r * 0.84 + 0.04, g * 0.84 + 0.04, b * 0.84 + 0.04
    C.accentDim[1], C.accentDim[2], C.accentDim[3] = r * 0.60, g * 0.60, b * 0.60
    C.accentPill[1], C.accentPill[2], C.accentPill[3] = 0.030 + r * 0.155, 0.030 + g * 0.155, 0.040 + b * 0.155
    C.accentBtn[1], C.accentBtn[2], C.accentBtn[3] = 0.030 + r * 0.225, 0.030 + g * 0.225, 0.040 + b * 0.225
    C.accentBtnHov[1], C.accentBtnHov[2], C.accentBtnHov[3] = 0.040 + r * 0.355, 0.040 + g * 0.355, 0.050 + b * 0.355
    C.accentBtnDn[1], C.accentBtnDn[2], C.accentBtnDn[3] = 0.020 + r * 0.150, 0.020 + g * 0.150, 0.030 + b * 0.150
    C.btnHov[1], C.btnHov[2], C.btnHov[3] = 0.075 + r * 0.055, 0.082 + g * 0.048, 0.098 + b * 0.050
    for _, fn in ipairs(themeHooks) do pcall(fn) end
end
function TCS.SyncTheme()
    local hub = _G.ArchmageX
    if not syncedTheme and hub and type(hub.OnThemeChange) == "function" then
        syncedTheme = true
        pcall(hub.OnThemeChange, hub, TCS.RefreshTheme)
    end
    TCS.RefreshTheme()
end
local function Fill(parent, layer, color, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(true) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    t:SetColorTexture(unpack(color))
    return t
end
local function Border(target, color, layer, inset, sub)
    local i = inset or 0
    local top = Fill(target, layer or "BORDER", color, sub)
    local bottom = Fill(target, layer or "BORDER", color, sub)
    local left = Fill(target, layer or "BORDER", color, sub)
    local right = Fill(target, layer or "BORDER", color, sub)
    top:SetPoint("TOPLEFT", i, -i); top:SetPoint("TOPRIGHT", -i, -i); top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT", i, i); bottom:SetPoint("BOTTOMRIGHT", -i, i); bottom:SetHeight(1)
    left:SetPoint("TOPLEFT", i, -i - 1); left:SetPoint("BOTTOMLEFT", i, i + 1); left:SetWidth(1)
    right:SetPoint("TOPRIGHT", -i, -i - 1); right:SetPoint("BOTTOMRIGHT", -i, i + 1); right:SetWidth(1)
    local edges = {top = top, bottom = bottom, left = left, right = right}
    function edges:SetColor(col)
        local r, g, b, a = unpack(col)
        top:SetColorTexture(r, g, b, a); bottom:SetColorTexture(r, g, b, a)
        left:SetColorTexture(r, g, b, a); right:SetColorTexture(r, g, b, a)
    end
    return edges
end
local function CornerTicks(frame, lenH, lenV)
    local overlay = CreateFrame("Frame", nil, frame); overlay:SetAllPoints(frame)
    if overlay.EnableMouse then overlay:EnableMouse(false) end
    if overlay.SetFrameLevel and frame.GetFrameLevel then overlay:SetFrameLevel(frame:GetFrameLevel() + 10) end
    local lh, lv = lenH or 7, lenV or 5
    local parts = {}
    for _, pt in ipairs({{"TOPLEFT", 2, -2}, {"TOPRIGHT", -2, -2}, {"BOTTOMLEFT", 2, 2}, {"BOTTOMRIGHT", -2, 2}}) do
        local h = Fill(overlay, "OVERLAY", C.accentDim); h:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); h:SetSize(lh, 1)
        local v = Fill(overlay, "OVERLAY", C.accentDim); v:SetPoint(pt[1], overlay, pt[1], pt[2], pt[3]); v:SetSize(1, lv)
        parts[#parts + 1] = h; parts[#parts + 1] = v
    end
    overlay.textures = parts
    function overlay:Paint() local r, g, b, a = unpack(C.accentDim); for _, t in ipairs(parts) do t:SetColorTexture(r, g, b, a) end end
    return overlay
end
local predictionColors = {YOU = {0.26, 0.92, 0.44}, TARGET = {1, 0.30, 0.32}, EVEN = {0.62, 0.67, 0.74}}
local neutralColor = {0.62, 0.67, 0.74}

local rows = {
    {id = "hit", label = "Hit % (physical)", icon = "Ability_DualWield",
        help = "Observed physical damage outcomes retained by the current filter mode. Landed / attempts. Blocks and absorbs count as landed; misses, dodges, parries, resists, evades, immunes and deflects do not. Physical abilities and auto-attacks cannot be separated. Unfiltered mode includes all attackers; isolation is an experimental timing estimate."},
    {id = "spellhit", label = "Spell hit % (magic)", icon = "Spell_Frost_FrostBolt02",
        help = "Observed nonphysical damage outcomes retained by the current filter mode. This is a damage-school approximation: physical spells cannot be identified. Unfiltered mode includes all attackers and delivered periodic ticks. Isolation timing-matches your casts and can miss ticks, procs and channels."},
    {id = "crit", label = "Critical % (physical)", icon = "Ability_BackStab",
        help = "Critical physical events / landed physical events with readable crit flags. Crushing and glancing hits are not crits. This includes physical abilities as well as melee swings."},
    {id = "spellcrit", label = "Spell critical % (magic)", icon = "Spell_Fire_FlameBolt",
        help = "Critical nonphysical events / landed nonphysical events with readable crit flags. Periodic ticks are included if delivered. This is an observed rate, not your character-sheet crit chance."},
    {id = "dpsout", label = "DPS to target", icon = "Ability_Warrior_OffensiveStance",
        help = "Damage retained by the current filter mode / tracked engagement seconds, summed across engagements. Unfiltered mode includes pets, allies and other players. Experimental isolation keeps one-to-one timing matches to your own swings/casts, but cannot prove who dealt a coincident hit. Off-screen gaps are excluded from the clock."},
    {id = "dpsin", label = "DPS to you", icon = "Ability_Warrior_DefensiveStance",
        help = "All observed damage received by you while this target is selected / tracked selected-target engagement seconds. An estimate of this target's DPS in a one-enemy fight. Other attackers cannot be separated; unselected-target periods are excluded."},
    {id = "maxout", label = "Largest hit to target", icon = "INV_Sword_48", tall = true,
        help = "Largest single observed damage event received by this target / the largest other recorded hit. The second value fills after two damage events even if the opening hit stays largest all fight. Two equal hits can occupy both positions. The event supplies a damage school and crit flag, but no attacker or ability ID. A DoT tick can qualify."},
    {id = "maxin", label = "Largest hit to you", icon = "Ability_Warrior_ShieldBash", tall = true,
        help = "Largest single observed damage event received by you while this target was selected / the largest other recorded hit. The second value fills after two damage events. Two equal hits can occupy both positions. The attacker and ability are unknown, so this is a target-attribution estimate."},
    {id = "holy", label = "Holy resist outcomes", icon = "Spell_Holy_HolyBolt"},
    {id = "fire", label = "Fire resist outcomes", icon = "Spell_Fire_FireBolt02"},
    {id = "nature", label = "Nature resist outcomes", icon = "Spell_Nature_Lightning"},
    {id = "frost", label = "Frost resist outcomes", icon = "Spell_Frost_FrostBolt02"},
    {id = "shadow", label = "Shadow resist outcomes", icon = "Spell_Shadow_ShadowBolt"},
    {id = "arcane", label = "Arcane resist outcomes", icon = "Spell_Arcane_Arcane01"},
    {id = "time", label = "Time in combat", icon = "INV_Misc_PocketWatch_01",
        help = "Current tracked engagement duration. Resets when your readable threat membership ends, the target leaves combat, or you leave combat. Threat state 0 still means engaged. If threat is restricted, the unit/player combat flags provide an approximate timer. Losing sight of a unit pauses the clock."},
    {id = "winner", label = "Winner", icon = "Ability_DualWield",
        help = "Compares target health / DPS to target with your health / DPS to you. YOU is green, TARGET is red, EVEN is neutral. Updates about every 0.1 seconds. If usable health is unavailable, the optional DPS fallback assumes equal remaining health and chooses the side doing more observed DPS. The hover details identify the method. See settings for measurement limits."},
}
TCS.Rows, TCS.RowsByID = rows, {}
for _, row in ipairs(rows) do
    if not row.help then
        row.help = "Resistance proxy: observed full RESIST outcomes / (landed events + full RESIST outcomes) for this single damage school. Not a resistance rating or a partial-mitigation percentage. The client may report spell misses as RESIST. Mixed-school and unreadable-school outcomes are excluded. No samples means unknown."
    end
    TCS.RowsByID[row.id] = row
end

local function Font(parent, size, color)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(fontPath, size, "OUTLINE")
    text:SetTextColor(unpack(color or C.text))
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return text
end

local PANEL_R, PANEL_G, PANEL_B = C.hull[1], C.hull[2], C.hull[3]

local function BlackBox(frame, alpha, border, opts)
    opts = opts or {}
    frame.background = Fill(frame, "BACKGROUND", {PANEL_R, PANEL_G, PANEL_B, alpha}, 0)
    frame.background:SetPoint("TOPLEFT", frame, "TOPLEFT", border, -border)
    frame.background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -border, border)
    Border(frame, C.black, "BORDER", 0, 0)
    frame.innerBorder = Border(frame, C.border, "BORDER", 1, 1)
    if opts.crown then
        frame.topStripe = Fill(frame, "OVERLAY", C.accent)
        frame.topStripe:SetPoint("TOPLEFT", 2, -2); frame.topStripe:SetPoint("TOPRIGHT", -2, -2); frame.topStripe:SetHeight(2)
    end
    if opts.corners then frame.cornerTicks = CornerTicks(frame, opts.tickW or 7, opts.tickH or 5) end
    if opts.headerH then
        local hdr = Fill(frame, "BACKGROUND", C.chrome, 1)
        hdr:SetPoint("TOPLEFT", 2, -4); hdr:SetPoint("TOPRIGHT", -2, -4); hdr:SetHeight(opts.headerH)
        local line = Fill(frame, "BORDER", C.hairline, 2)
        line:SetPoint("TOPLEFT", 2, -(4 + opts.headerH)); line:SetPoint("TOPRIGHT", -2, -(4 + opts.headerH)); line:SetHeight(1)
        local emblem = CreateFrame("Frame", nil, frame)
        emblem:SetPoint("TOPLEFT", 12, -10); emblem:SetSize(26, 26)
        Fill(emblem, "BACKGROUND", C.black):SetAllPoints(emblem)
        emblem.border = Border(emblem, C.accentDim, "BORDER", 0)
        local emblemTex = emblem:CreateTexture(nil, "ARTWORK")
        emblemTex:SetPoint("TOPLEFT", emblem, "TOPLEFT", 1, -1); emblemTex:SetPoint("BOTTOMRIGHT", emblem, "BOTTOMRIGHT", -1, 1)
        emblemTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\TargetCombatStats\\Icon")
        if emblemTex.SetTexCoord then emblemTex:SetTexCoord(0.03, 0.97, 0.03, 0.97) end
        frame.headerIcon = emblem
    end
    if opts.footerH then
        local ftr = Fill(frame, "BACKGROUND", C.chrome, 1)
        ftr:SetPoint("BOTTOMLEFT", 2, 2); ftr:SetPoint("BOTTOMRIGHT", -2, 2); ftr:SetHeight(opts.footerH)
        local fLine = Fill(frame, "BORDER", C.hairline, 2)
        fLine:SetPoint("BOTTOMLEFT", 2, 2 + opts.footerH); fLine:SetPoint("BOTTOMRIGHT", -2, 2 + opts.footerH); fLine:SetHeight(1)
    end
    if opts.crown or opts.corners or opts.headerH then
        UI.OnTheme(function()
            if frame.topStripe then frame.topStripe:SetColorTexture(unpack(C.accent)) end
            if frame.cornerTicks then frame.cornerTicks:Paint() end
            if frame.headerIcon then frame.headerIcon.border:SetColor(C.accentDim) end
        end)
    end
end

local function Explain(owner, title, body, extra)
    if not GameTooltip or GameTooltip:IsForbidden() then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    GameTooltip:AddLine(body, 0.85, 0.85, 0.85, true)
    if extra then GameTooltip:AddLine(extra, 1, 0.75, 0.35, true) end
    GameTooltip:Show()
end

local function HideTip()
    if GameTooltip and not GameTooltip:IsForbidden() then GameTooltip:Hide() end
end

local function Comma(value)
    local s = tostring(math.floor(value + 0.5))
    local changed
    repeat s, changed = s:gsub("^(%-?%d+)(%d%d%d)", "%1,%2") until changed == 0
    return s
end

local function TextWidth(text)
    return text.GetUnboundedStringWidth and text:GetUnboundedStringWidth() or text:GetStringWidth()
end

local function BufferedWidth(previous, required)
    if previous and required <= previous then return previous end
    return math.ceil((math.max(64, required) + 16) / 32) * 32
end

local function Value(def, record, now)
    if not record then return "--", nil, nil, def.id == "winner" and neutralColor or nil end
    local id, model = def.id, TCS.model
    if id == "hit" or id == "spellhit" or id == "crit" or id == "spellcrit" then
        local critical = id == "crit" or id == "spellcrit"
        local bucket = (id == "spellhit" or id == "spellcrit") and "magic" or "physical"
        local rate, samples = model:Rate(record, bucket, critical)
        local count = critical and record[bucket].critical or record[bucket].landed
        local description = critical and "critical hits" or "landed hits (misses excluded)"
        return string.format("%.1f%% / %s", rate, Comma(count)),
            (samples == 0 and "No samples yet; starts at 100%. " or (Comma(samples) .. " observed samples. ")) .. "Second value: " .. description .. "."
    elseif id == "dpsout" or id == "dpsin" then
        local dps = model:DPS(record, id == "dpsout" and "out" or "in", now)
        local total = id == "dpsout" and record.outTotal or record.inTotal
        local count = id == "dpsout" and record.outHits or record.inHits
        return (dps and string.format("%.1f", dps) or "--") .. " / " .. Comma(count),
            "Observed damage total: " .. Comma(total) .. ". Second value: total landed hits, including blocks/absorbs; misses excluded."
    elseif id == "maxout" or id == "maxin" then
        local peak = record[id == "maxout" and "maxOut" or "maxIn"]
        local prior = record[id == "maxout" and "previousMaxOut" or "previousMaxIn"]
        if not peak then return "-- / --", nil, "No damage observed" end
        local detail = TCS.SchoolName(peak.school) .. (peak.critical and "; critical" or "") .. "; ability unknown"
        return Comma(peak.amount) .. " / " .. (prior and Comma(prior.amount) or "--"), nil, detail
    elseif id == "winner" then
        local winner, targetSeconds, playerSeconds, method, reason = model:Prediction(record, now,
            TCS.playerHealth, TCS.db.predictionFallback)
        if not winner then return "--", reason, nil, neutralColor end
        if method == "dps" then
            return winner, "DPS fallback: health is unavailable. Assumes equal remaining health and compares the accumulated observed DPS on each side. Disable this fallback in settings to require health data.",
                nil, predictionColors[winner]
        end
        local function Seconds(value)
            return value == math.huge and "not falling (0 DPS)" or string.format("%.1fs", value)
        end
        local extra = "Health-based prediction. Time to zero HP: target " .. Seconds(targetSeconds) .. "; you " .. Seconds(playerSeconds) .. "."
        if record.health.estimated or TCS.playerHealth.estimated then
            extra = extra .. " Health is estimated from observed damage/healing."
        end
        if record.health.assumedFull or TCS.playerHealth.assumedFull then
            extra = extra .. " Hidden starting health was assumed full."
        end
        return winner, extra, nil, predictionColors[winner]
    elseif id == "time" then
        local seconds = model:Time(record, now)
        local value = string.format("%d:%04.1f", math.floor(seconds / 60), seconds % 60)
        if record.paused then value = value .. " (paused)" end
        return value, record.approximateTime and "Threat was unavailable; this engagement uses a combat-state estimate." or nil
    else
        local resistance = record.schools[id]
        if resistance.samples == 0 then return "-- / 0", "No single-school samples. Resistance is unknown. Second value: full RESIST outcomes." end
        return string.format("%.1f%% / %s", 100 * resistance.resisted / resistance.samples, Comma(resistance.resisted)),
            Comma(resistance.resisted) .. " RESIST outcomes / " .. Comma(resistance.samples) .. " samples."
    end
end

local function HistoryValue(def, entry)
    if not entry then return "--", "No completed fights saved for this mob name and level yet.", nil, neutralColor end
    local id = def.id
    if id == "hit" or id == "spellhit" or id == "crit" or id == "spellcrit" then
        local critical = id == "crit" or id == "spellcrit"
        local bucket = (id == "spellhit" or id == "spellcrit") and "magic" or "physical"
        local rate, samples = TCS.model:Rate(entry, bucket, critical)
        local count = critical and entry[bucket].critical or entry[bucket].landed
        return (samples > 0 and string.format("%.1f%%", rate) or "--") .. " / " .. Comma(count),
            "Pooled rate across saved fights, weighted by observed samples. Second value: total " .. (critical and "critical" or "landed") .. " hits."
    elseif id == "dpsout" or id == "dpsin" then
        local duration = id == "dpsout" and entry.duration or entry.incomingDuration
        local amount = id == "dpsout" and entry.outTotal or entry.inTotal
        local count = id == "dpsout" and entry.outHits or entry.inHits
        return (duration >= 0.05 and string.format("%.1f", amount / duration) or "--") .. " / " .. Comma(count),
            "Total observed damage / total tracked seconds across saved fights. Incoming time includes only periods when this enemy was selected. Second value: total landed hits."
    elseif id == "maxout" or id == "maxin" then
        local direction = id == "maxout" and "Out" or "In"
        local function Record(prefix)
            local amount = entry[prefix .. direction]
            return amount > 0 and Comma(amount) or "--"
        end
        return Record("highest") .. " / " .. Record("second"),
            "Highest two positive damage events across saved fights for this mob name and level. Equal hits can occupy both positions. Older peak averages cannot recover individual records; records begin with fights saved in version 0.4.2 or later.", "Highest / second-highest"
    elseif id == "time" then
        local seconds = entry.duration / entry.fights
        return string.format("%d:%04.1f", math.floor(seconds / 60), seconds % 60),
            "Total tracked combat time / " .. Comma(entry.fights) .. " saved fights. Coverage gaps are excluded from tracked seconds.", "Avg. combat time"
    elseif id == "winner" then
        local winner = TCS.history:Winner(entry)
        return winner or "--",
            "Most common final prediction from fights with readable death evidence. YOU: " .. Comma(entry.winnerYOU) .. "; TARGET: " .. Comma(entry.winnerTARGET)
                .. "; neither: " .. Comma(entry.winnerNeither) .. ". Lost aggro, interrupted/unconfirmed endings and even predictions count as neither. A tied or empty history shows --.",
            "Usual winner", winner and predictionColors[winner] or neutralColor
    else
        local resistance = entry.schools[id]
        return (resistance.samples > 0 and string.format("%.1f%%", 100 * resistance.resisted / resistance.samples) or "--") .. " / " .. Comma(resistance.resisted),
            "Pooled full-resist outcome frequency across saved fights. Second value: total full RESIST outcomes. This remains an outcome proxy, not a resistance rating."
    end
end

local WHITE_COLOR = {1, 1, 1}
local shownRowsScratch, layoutScratch = {}, {}

function TCS.RefreshUI()
    if not TCS.window then return end
    local frame, db = TCS.window, TCS.db
    if not db or not db.enabled then
        if frame:IsShown() then frame:Hide() end
        return
    end
    local record, now = TCS.current, GetTime()
    local titleRecord = record or TCS.ignoredTarget
    frame.background:SetColorTexture(PANEL_R, PANEL_G, PANEL_B, db.opacity)
    frame.title:SetText(titleRecord and (titleRecord.name .. (titleRecord.level and " - Level " .. titleRecord.level or "")) or "Select an enemy")
    local state = "No target"
    if record then
        if record.pendingStop then state = "Finishing combat"
        elseif record.paused then state = "Tracking paused"
        elseif record.active then state = "In combat"
        else state = "Combat ended / waiting" end
        if record.limitedIdentity then state = state .. " | temporary identity" end
    elseif TCS.ignoredTarget then
        state = TCS.ignoredReason == "denied" and "Enemy tapped by another player" or "Tap status unavailable - target ignored"
    elseif TCS.friendlyTarget then state = "Select a hostile target" end
    if db.isolateStats then
        local safe, reason = TCS.CanSaveIsolatedFight()
        state = state .. (safe and " | isolation" or " | isolation: " .. reason .. ", not saved")
    end
    frame.subtitle:SetText(state)

    local entry = TCS.history and TCS.history:Get(record)
    local history = db.showHistory
    frame.currentHeader:SetText("Current")
    local fights = entry and entry.fights or 0
    frame.historyHeader:SetText((db.isolateStats and "Isolated history (" or "History (")
        .. Comma(fights) .. (fights == 1 and " fight)" or " fights)"))
    local labelWidth, currentWidth = 0, TextWidth(frame.currentHeader)
    local historyWidth = TextWidth(frame.historyHeader)
    local width, y = math.max(280, TextWidth(frame.title) + 24), history and 69 or 49
    for i = #shownRowsScratch, 1, -1 do shownRowsScratch[i] = nil end
    for i = #layoutScratch, 1, -1 do layoutScratch[i] = nil end
    local shownRows, layout = shownRowsScratch, layoutScratch
    layout[1] = history and "history" or "current"
    layout[2] = db.showSubtext and "subtext" or "compact"
    layout[3] = db.isolateStats and "isolated" or "unfiltered"
    for _, id in ipairs(db.rowOrder) do
        local def = TCS.RowsByID[id]
        local row = frame.rows[def.id]
        if db.visible[def.id] then
            layout[#layout + 1] = id
            local value, extra, detail, color = Value(def, record, now)
            local col = color or WHITE_COLOR
            row.value:SetText(value)
            row.value:SetTextColor(col[1], col[2], col[3])
            row.detail:SetText(detail or "")
            row.extra = (extra or "") .. (detail and ((extra and "\n" or "") .. detail) or "")
            if db.showSubtext then row.detail:Show() else row.detail:Hide() end
            if history then
                local cached, cachedExtra, cachedDetail, cachedColor = HistoryValue(def, entry)
                local ccol = cachedColor or WHITE_COLOR
                row.history:SetText(cached)
                row.history:SetTextColor(ccol[1], ccol[2], ccol[3])
                row.historyDetail:SetText(cachedDetail or "")
                row.history:Show()
                if db.showSubtext then row.historyDetail:Show() else row.historyDetail:Hide() end
                row.extra = (row.extra ~= "" and row.extra .. "\n\n" or "") .. "History: " .. cachedExtra
                historyWidth = math.max(historyWidth, TextWidth(row.history), db.showSubtext and TextWidth(row.historyDetail) or 0)
            else row.history:Hide(); row.historyDetail:Hide() end
            local height = db.showSubtext and (def.tall or history and (def.id == "time" or def.id == "winner")) and 36 or 23
            if row._lastY ~= y or row._lastH ~= height then
                row:SetPoint("TOPLEFT", frame, "TOPLEFT", 7, -y)
                row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -7, -y)
                row:SetHeight(height)
                row._lastY, row._lastH = y, height
            end
            labelWidth = math.max(labelWidth, TextWidth(row.label))
            currentWidth = math.max(currentWidth, TextWidth(row.value))
            shownRows[#shownRows + 1] = row
            row.bandAlpha = (#shownRows % 2 == 0) and 0.45 or 0.15
            if row.bg and not row.hovered then row.bg:SetColorTexture(C.card[1], C.card[2], C.card[3], row.bandAlpha * db.opacity) end
            row:Show()
            y = y + height
        else row:Hide() end
    end
    local layoutKey = table.concat(layout, ":")
    if frame.layoutKey ~= layoutKey then
        frame.layoutKey, frame.currentWidth, frame.historyWidth, frame.bufferedWidth = layoutKey, nil, nil, nil
    end
    frame.currentWidth = BufferedWidth(frame.currentWidth, currentWidth)
    frame.historyWidth = BufferedWidth(frame.historyWidth, historyWidth)
    currentWidth, historyWidth = frame.currentWidth, frame.historyWidth
    local currentX = 23 + labelWidth + 20
    local historyX = currentX + currentWidth + 26
    if #shownRows > 0 then
        width = math.max(width, history and historyX + historyWidth + 20 or currentX + currentWidth + 20)
    else y = 49 end
    for _, row in ipairs(shownRows) do
        row.value:ClearAllPoints()
        row.value:SetPoint("TOPLEFT", row, "TOPLEFT", currentX, -3)
        row.value:SetWidth(currentWidth)
        row.detail:SetWidth(history and historyX - 33 or width - 46)
        if history then
            row.history:ClearAllPoints()
            row.history:SetPoint("TOPLEFT", row, "TOPLEFT", historyX, -3)
            row.history:SetWidth(historyWidth)
            row.historyDetail:ClearAllPoints()
            row.historyDetail:SetPoint("TOPLEFT", row, "TOPLEFT", historyX, -19)
            row.historyDetail:SetWidth(historyWidth)
        end
    end
    if history and #shownRows > 0 then
        frame.currentHeader:ClearAllPoints(); frame.historyHeader:ClearAllPoints()
        frame.currentHeader:SetPoint("TOPLEFT", frame, "TOPLEFT", currentX + 7, -49)
        frame.historyHeader:SetPoint("TOPLEFT", frame, "TOPLEFT", historyX + 7, -49)
        frame.currentHeader:Show(); frame.historyHeader:Show()
    else frame.currentHeader:Hide(); frame.historyHeader:Hide() end
    width = math.max(width, TextWidth(frame.subtitle) + 24)
    frame.bufferedWidth = BufferedWidth(frame.bufferedWidth, width)
    local finalWidth, finalHeight = math.min(900, frame.bufferedWidth), y + 10
    if frame:GetWidth() ~= finalWidth or frame:GetHeight() ~= finalHeight then frame:SetSize(finalWidth, finalHeight) end
    frame.title:SetWidth(frame:GetWidth() - 22)
    if db.enabled then frame:Show() else frame:Hide() end
end

function TCS.RefreshOptions()
    local panel = TCS.options
    if not panel then return end
    panel.refreshing = true
    for id, check in pairs(panel.checks) do check:SetChecked(TCS.db.visible[id]) end
    panel.lock:SetChecked(TCS.db.locked)
    panel.enabled:SetChecked(TCS.db.enabled)
    panel.fallback:SetChecked(TCS.db.predictionFallback)
    panel.history:SetChecked(TCS.db.showHistory)
    panel.subtext:SetChecked(TCS.db.showSubtext)
    panel.isolationStatus:SetText("Individual-stat isolation: " .. (TCS.db.isolateStats and "On" or "Off") ..
        "  |  /tcs isolate on/off")
    panel.opacity:SetValue(TCS.db.opacity)
    if panel.opacity.UpdateFill then panel.opacity.UpdateFill(TCS.db.opacity) end
    panel.opacityLabel:SetText(string.format("Background opacity: %d%%", math.floor(TCS.db.opacity * 100 + 0.5)))
    panel.refreshing = false
    TCS.RefreshRowOrder()
end

function TCS.RefreshRowOrder()
    local panel = TCS.orderWindow
    if not panel then return end
    for index, id in ipairs(TCS.db.rowOrder) do
        local row = panel.rows[index]
        row.id = id
        row.label:SetText(index .. ". " .. TCS.RowsByID[id].label .. (TCS.db.visible[id] and "" or " (hidden)"))
        row.up:SetEnabled(index > 1)
        row.down:SetEnabled(index < #TCS.db.rowOrder)
    end
end

function TCS.MoveRow(id, direction)
    local order = TCS.db.rowOrder
    for index, item in ipairs(order) do
        if item == id then
            local other = index + direction
            if other < 1 or other > #order then return end
            order[index], order[other] = order[other], order[index]
            TCS.RefreshRowOrder()
            TCS.RefreshUI()
            return
        end
    end
end

function TCS.ResetRowOrder()
    TCS.db.rowOrder = {}
    for _, def in ipairs(rows) do TCS.db.rowOrder[#TCS.db.rowOrder + 1] = def.id end
    TCS.RefreshRowOrder()
    TCS.RefreshUI()
end

function TCS.OpenRowOrder()
    TCS.OpenOptions()
    TCS.RefreshRowOrder()
    TCS.orderWindow:Show()
end

local function Confirm(key, text, callback, data)
    if not StaticPopup_Show then return end
    StaticPopupDialogs = StaticPopupDialogs or {}
    StaticPopupDialogs[key] = {text = text, button1 = "Clear", button2 = "Cancel",
        OnAccept = function() callback(data); TCS.RefreshUI() end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3}
    StaticPopup_Show(key)
end

function TCS.ConfirmForgetMob()
    local entry = TCS.history:Get(TCS.current or TCS.ignoredTarget)
    if not entry then return end
    local data = {name = entry.name, level = entry.level}
    Confirm("TARGETCOMBATSTATS_FORGET_MOB", "Forget saved fights for " .. data.name .. " - Level " .. data.level
        .. " in " .. (TCS.db.isolateStats and "isolated" or "unfiltered") .. " history?",
        function(mob) TCS.history:Forget(mob.name, mob.level) end, data)
end

function TCS.ConfirmClearMobHistory()
    Confirm("TARGETCOMBATSTATS_CLEAR_MOBS", "Clear all saved mob history for this character, including both unfiltered and isolated history?",
        function() TCS.history:Clear() end)
end

function TCS.OpenOptions()
    if not TCS.options then return end
    TCS.RefreshOptions()
    TCS.options:Show()
end

local function Check(parent, label, x, y, callback)
    local check = CreateFrame("CheckButton", nil, parent)
    check:SetSize(16, 16)
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 3)
    Fill(check, "BACKGROUND", C.well, 0):SetAllPoints(check)
    local border = Border(check, C.border, "BORDER", 0)
    local tick = Fill(check, "OVERLAY", C.accentBright)
    tick:SetPoint("TOPLEFT", 3, -3); tick:SetPoint("BOTTOMRIGHT", -3, 3); tick:Hide()
    check.label = Font(check, 10.5, C.text)
    check.label:SetPoint("LEFT", check, "RIGHT", 7, 0)
    check.label:SetText(label)
    local origSetChecked = check.SetChecked
    check.SetChecked = function(self, v)
        if origSetChecked then origSetChecked(self, v) end
        tick:SetShown(v == true)
    end
    local function Paint()
        tick:SetColorTexture(unpack(C.accentBright))
        border:SetColor(check.hovered and C.accentBright or C.border)
    end
    check:SetScript("OnEnter", function() check.hovered = true; Paint() end)
    check:SetScript("OnLeave", function() check.hovered = false; Paint() end)
    check:SetScript("OnClick", function(self)
        local c = self:GetChecked() == true
        tick:SetShown(c)
        callback(c)
    end)
    UI.OnTheme(Paint); Paint()
    return check
end

local function Button(parent, label, width, callback, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 22)
    b.uiStyle = style or "default"
    b.enabled = true
    b.bg = Fill(b, "BACKGROUND", C.btn, 0); b.bg:SetAllPoints(b)
    b.border = Border(b, C.hairline, "BORDER", 0)
    local sheen = Fill(b, "BORDER", C.sheen, 1)
    sheen:SetPoint("TOPLEFT", 1, -1); sheen:SetPoint("TOPRIGHT", -1, -1); sheen:SetHeight(1)
    b.label = b:CreateFontString(nil, "OVERLAY")
    b.label:SetFont(fontPath, 10, "")
    if b.label.SetShadowOffset then b.label:SetShadowOffset(1, -1) end
    if b.label.SetShadowColor then b.label:SetShadowColor(0, 0, 0, 0.85) end
    b.label:SetPoint("CENTER"); b.label:SetJustifyH("CENTER"); b.label:SetText(label)
    function b:SetText(t) b.label:SetText(t) end
    function b:PaintState()
        local hov, dn, en = b.hovered == true, b.pressed == true, b.enabled ~= false
        if not en then
            b.bg:SetColorTexture(unpack(C.chrome))
            b.border:SetColor(C.hairline)
            b.label:SetTextColor(unpack(C.muted))
            return
        end
        if b.uiStyle == "close" then
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.closeHov or C.btn)))
            b.border:SetColor(hov and C.closeBorder or C.hairline)
            b.label:SetTextColor(unpack(hov and {1, 1, 1, 1} or C.btnText))
        elseif b.uiStyle == "accent" then
            b.bg:SetColorTexture(unpack(dn and C.accentBtnDn or (hov and C.accentBtnHov or C.accentBtn)))
            b.border:SetColor(hov and C.accentBright or C.accentSoft)
            b.label:SetTextColor(1, 1, 1, 1)
        else
            b.bg:SetColorTexture(unpack(dn and C.btnDn or (hov and C.btnHov or C.btn)))
            b.border:SetColor(hov and C.accentDim or C.hairline)
            b.label:SetTextColor(unpack(hov and C.text or C.btnText))
        end
    end
    local origSetEnabled = b.SetEnabled
    function b:SetEnabled(v)
        b.enabled = v ~= false
        if origSetEnabled then origSetEnabled(b, b.enabled) end
        b:PaintState()
    end
    b:SetScript("OnEnter", function() b.hovered = true; b:PaintState() end)
    b:SetScript("OnLeave", function() b.hovered = false; b.pressed = false; b:PaintState() end)
    b:SetScript("OnMouseDown", function() b.pressed = true; b:PaintState() end)
    b:SetScript("OnMouseUp", function() b.pressed = false; b:PaintState() end)
    b:SetScript("OnClick", callback)
    UI.OnTheme(function() b:PaintState() end); b:PaintState()
    return b
end

function TCS.CreateUI()
    TCS.SyncTheme()
    local db = TCS.db
    local frame = CreateFrame("Frame", "TargetCombatStatsWindow", UIParent)
    TCS.window = frame
    frame:Hide()
    frame:SetFrameStrata("LOW")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    BlackBox(frame, db.opacity, 2, {crown = true, corners = true, tickW = 6, tickH = 4})
    frame.title = Font(frame, 13, C.text)
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    frame.subtitle = Font(frame, 10, C.muted)
    frame.subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -28)
    local hdrRule = Fill(frame, "BORDER", C.hairline, 2)
    hdrRule:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -45); hdrRule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -45); hdrRule:SetHeight(1)
    frame.currentHeader = Font(frame, 10, C.muted)
    frame.historyHeader = Font(frame, 10, C.muted)
    frame.rows = {}
    frame:SetPoint("TOPLEFT", UIParent, db.position.relativePoint, db.position.x, db.position.y)
    frame:SetScript("OnDragStart", function(self)
        if not db.locked then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local scale = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local left, top, screenHeight = self:GetLeft(), self:GetTop(), UIParent:GetHeight()
        if TCS.IsNumber(left) and TCS.IsNumber(top) and TCS.IsNumber(screenHeight) and TCS.IsNumber(scale) then
            db.position = {relativePoint = "TOPLEFT", x = left * scale, y = top * scale - screenHeight}
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", db.position.x, db.position.y)
        end
    end)
    frame:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then TCS.OpenOptions() end
    end)
    frame:SetScript("OnEnter", function(self)
        Explain(self, "Target Combat Stats", "Drag to move; right-click for settings. Enable enemy nameplates with V. Current stats track this unique target during this login. History pools finished fights for the same mob name and level and saves per character across logins.")
    end)
    frame:SetScript("OnLeave", HideTip)

    for _, def in ipairs(rows) do
        local row = CreateFrame("Frame", nil, frame)
        frame.rows[def.id] = row
        row:EnableMouse(true)
        row.bg = Fill(row, "BACKGROUND", {C.card[1], C.card[2], C.card[3], 0.25}, 1)
        row.bg:SetAllPoints(row)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(16, 16)
        row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -3)
        row.icon:SetTexture(ICON .. def.icon)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.label = Font(row, 11, C.text)
        row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 23, -4)
        row.label:SetText(def.label)
        row.value = Font(row, 11)
        row.value:SetJustifyH("RIGHT")
        row.value:SetPoint("TOPRIGHT", row, "TOPRIGHT", -3, -4)
        row.detail = Font(row, 10, C.muted)
        row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", 23, -19)
        row.history = Font(row, 11)
        row.history:SetJustifyH("RIGHT")
        row.historyDetail = Font(row, 9, C.muted)
        row.historyDetail:SetJustifyH("RIGHT")
        row:SetScript("OnEnter", function(self)
            self.hovered = true
            self.bg:SetColorTexture(C.rowHover[1], C.rowHover[2], C.rowHover[3], 0.85)
            Explain(self, def.label, def.help, self.extra)
        end)
        row:SetScript("OnLeave", function(self)
            self.hovered = false
            self.bg:SetColorTexture(C.card[1], C.card[2], C.card[3], (self.bandAlpha or 0.25) * db.opacity)
            HideTip()
        end)
        -- Dragging over any row also moves the window.
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", function() if not db.locked then frame:StartMoving() end end)
        row:SetScript("OnDragStop", function() frame:GetScript("OnDragStop")(frame) end)
        row:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then TCS.OpenOptions() end end)
    end

    local panel = CreateFrame("Frame", "TargetCombatStatsOptions", UIParent)
    TCS.options = panel
    panel:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(panel) elseif panel.SetToplevel then panel:SetToplevel(true) end
    panel:SetSize(540, 896)
    panel:SetScale(math.min(1, math.max(0.5, (UIParent:GetHeight() - 24) / 896)))
    panel:SetPoint("CENTER")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    BlackBox(panel, 1.00, 2, {crown = true, corners = true, headerH = 38, footerH = 92})
    local title = Font(panel, 14, C.text)
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 46, -15)
    title:SetText("TARGET COMBAT STATS")
    local pill = CreateFrame("Frame", nil, panel); pill:SetSize(48, 18); pill:SetPoint("LEFT", title, "RIGHT", 10, 0)
    pill.bg = Fill(pill, "BACKGROUND", C.accentPill); pill.bg:SetAllPoints(pill)
    pill.border = Border(pill, C.accentDim, "BORDER", 0)
    local vtext = Font(pill, 10, C.accentBright); vtext:SetPoint("CENTER"); vtext:SetJustifyH("CENTER"); vtext:SetText("v" .. TCS.version)
    UI.OnTheme(function()
        pill.bg:SetColorTexture(unpack(C.accentPill))
        pill.border:SetColor(C.accentDim)
        vtext:SetTextColor(unpack(C.accentBright))
    end)
    local note = Font(panel, 10.5, C.muted)
    note:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -49)
    note:SetText("Choose visible rows. Hover a row for its measurement limits.")
    local close = Button(panel, "X", 24, function() panel:Hide() end, "close")
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -11)
    panel.checks = {}
    for i, def in ipairs(rows) do
        local column, line = math.floor((i - 1) / 8), (i - 1) % 8
        local check = Check(panel, def.label, 18 + column * 260, -72 - line * 25, function(checked)
            db.visible[def.id] = checked and true or false
            TCS.RefreshUI()
            TCS.RefreshRowOrder()
        end)
        check:HookScript("OnEnter", function(self) Explain(self, def.label, def.help) end)
        check:HookScript("OnLeave", HideTip)
        panel.checks[def.id] = check
    end
    panel.opacityLabel = Font(panel, 11, C.text)
    panel.opacityLabel:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -288)
    local slider = CreateFrame("Slider", nil, panel)
    panel.opacity = slider
    slider:SetOrientation("HORIZONTAL")
    slider:SetSize(232, 16)
    slider:SetPoint("TOPLEFT", panel, "TOPLEFT", 278, -286)
    slider:SetMinMaxValues(0, 1)
    slider:SetValueStep(0.05)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:EnableMouse(true)
    local track = Fill(slider, "BACKGROUND", C.well)
    track:SetPoint("LEFT", slider, "LEFT", 0, 0); track:SetPoint("RIGHT", slider, "RIGHT", 0, 0); track:SetHeight(4)
    local trTop = Fill(slider, "BORDER", C.hairline); trTop:SetPoint("LEFT", 0, 2); trTop:SetPoint("RIGHT", 0, 2); trTop:SetHeight(1)
    local trBot = Fill(slider, "BORDER", C.hairline); trBot:SetPoint("LEFT", 0, -2); trBot:SetPoint("RIGHT", 0, -2); trBot:SetHeight(1)
    local fill = Fill(slider, "ARTWORK", C.accent); fill:SetPoint("LEFT", track, "LEFT", 0, 0); fill:SetSize(1, 4)
    slider.fill = fill
    local thumb = Fill(slider, "OVERLAY", C.accentBright)
    thumb:SetSize(8, 14)
    slider:SetThumbTexture(thumb)
    function slider.UpdateFill(val)
        fill:SetWidth(math.max(1, 232 * math.max(0, math.min(1, val or 0))))
    end
    UI.OnTheme(function()
        fill:SetColorTexture(unpack(C.accent))
        thumb:SetColorTexture(unpack(C.accentBright))
    end)
    slider:SetScript("OnValueChanged", function(_, value)
        if panel.refreshing then return end
        db.opacity = math.max(0, math.min(1, value))
        slider.UpdateFill(db.opacity)
        TCS.RefreshUI()
        panel.opacityLabel:SetText(string.format("Background opacity: %d%%", math.floor(db.opacity * 100 + 0.5)))
    end)
    panel.lock = Check(panel, "Lock window position", 18, -318, function(checked) db.locked = checked and true or false end)
    panel.enabled = Check(panel, "Show window", 278, -318, function(checked)
        db.enabled = checked and true or false
        TCS.RefreshUI()
    end)
    panel.fallback = Check(panel, "Use DPS fallback when health is unavailable", 18, -346, function(checked)
        db.predictionFallback = checked and true or false
        TCS.RefreshUI()
    end)
    panel.fallback:HookScript("OnEnter", function(self)
        Explain(self, "DPS fallback", "Enabled by default. When health cannot be estimated, compares observed DPS assuming equal remaining health. YOU means outgoing DPS is higher, TARGET means incoming DPS is higher, and EVEN means equal rates. Disable to require usable health data.")
    end)
    panel.fallback:HookScript("OnLeave", HideTip)
    panel.history = Check(panel, "Show saved mob history column", 18, -374, function(checked)
        db.showHistory = checked and true or false
        TCS.RefreshUI()
    end)
    panel.history:HookScript("OnEnter", function(self)
        Explain(self, "Saved mob history", "Per-character averages by exact enemy name and level. Learns at the end of fights where you selected this enemy. Live fights do not change the cached column until they finish. Lost aggro counts as neither for Usual winner. Gear/level changes are not separate histories.")
    end)
    panel.history:HookScript("OnLeave", HideTip)
    panel.subtext = Check(panel, "Show row subtext", 278, -374, function(checked)
        db.showSubtext = checked and true or false
        TCS.RefreshUI()
    end)
    panel.subtext:HookScript("OnEnter", function(self)
        Explain(self, "Row subtext", "Show or hide all secondary text underneath row values, including damage-school descriptions and the History descriptions. Hiding it makes the rows shorter. Measurement details remain available on hover.")
    end)
    panel.subtext:HookScript("OnLeave", HideTip)
    local arrange = Button(panel, "Arrange rows...", 244, TCS.OpenRowOrder)
    arrange:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -408)
    local defaultOrder = Button(panel, "Restore default row order", 244, TCS.ResetRowOrder)
    defaultOrder:SetPoint("LEFT", arrange, "RIGHT", 16, 0)
    panel.isolationStatus = Font(panel, 10.5, C.muted)
    panel.isolationStatus:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -444)

    local limitsBox = CreateFrame("Frame", nil, panel)
    limitsBox:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -472)
    limitsBox:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 100)
    Fill(limitsBox, "BACKGROUND", C.well):SetAllPoints(limitsBox)
    Border(limitsBox, C.hairline, "BORDER", 0)
    panel.limitsTitle = Font(limitsBox, 11.5, C.accentBright)
    panel.limitsTitle:SetPoint("TOPLEFT", limitsBox, "TOPLEFT", 12, -10)
    panel.limitsTitle:SetText("MEASUREMENT LIMITS")
    UI.OnTheme(function() panel.limitsTitle:SetTextColor(unpack(C.accentBright)) end)
    panel.limits = Font(limitsBox, 10.5, C.muted)
    panel.limits:SetPoint("TOPLEFT", limitsBox, "TOPLEFT", 12, -30)
    panel.limits:SetWidth(484)
    panel.limits:SetHeight(278)
    panel.limits:SetWordWrap(true)
    panel.limits:SetText("Unfiltered mode includes all attackers' target damage. Incoming events are damage received by you; their selected-enemy source is an estimate. Grey/unknown taps are ignored.\n\nIsolation (off by default) timing-matches swings and harmful casts. Unused signals are allowed; ambiguous outcomes are dropped. DoTs, procs, channels and overlaps can be missed; coincident hits can be someone else's.\n\nIsolated history is separate. Group, pet, unknown-status and incomplete filtered fights are not saved. Changing mode restarts session stats and retains both histories.\n\nPrediction uses observed DPS and health estimates; it assumes full health if starting health is hidden. Missed events and regeneration can distort it. DPS fallback assumes equal remaining health.\n\nHistory pools rates and damage/seconds; time averages per fight. Largest hits keep the highest two events across saved fights, starting with 0.4.2. Usual winner uses final death predictions; lost aggro counts as neither. Saved per character/name/level; gear changes are not separated. Resist outcomes are not resistance ratings.")
    local resetTarget = Button(panel, "Reset target stats", 158, function() TCS.ResetTarget() end)
    resetTarget:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 18, 62)
    local resetAll = Button(panel, "Clear session stats", 158, function() TCS.ClearHistory() end)
    resetAll:SetPoint("LEFT", resetTarget, "RIGHT", 15, 0)
    local position = Button(panel, "Reset position", 158, function() TCS.ResetPosition() end)
    position:SetPoint("LEFT", resetAll, "RIGHT", 15, 0)
    panel.forgetMob = Button(panel, "Forget this mob + level", 244, TCS.ConfirmForgetMob)
    panel.forgetMob:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 18, 34)
    panel.clearMobs = Button(panel, "Clear saved mob history", 244, TCS.ConfirmClearMobHistory, "close")
    panel.clearMobs:SetPoint("LEFT", panel.forgetMob, "RIGHT", 16, 0)
    local hint = Font(panel, 10, C.muted)
    hint:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 18, 12)
    hint:SetText("Current stats reset on reload. Mob history saves per character.")
    local orderPanel = CreateFrame("Frame", "TargetCombatStatsRowOrder", panel)
    TCS.orderWindow = orderPanel
    orderPanel:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(orderPanel) elseif orderPanel.SetToplevel then orderPanel:SetToplevel(true) end
    orderPanel:SetSize(504, 536)
    orderPanel:SetPoint("CENTER", panel, "CENTER", 0, 0)
    orderPanel:SetClampedToScreen(true)
    orderPanel:EnableMouse(true)
    BlackBox(orderPanel, 1.00, 2, {crown = true, corners = true, headerH = 38, footerH = 44})
    local orderTitle = Font(orderPanel, 14, C.text)
    orderTitle:SetPoint("TOPLEFT", orderPanel, "TOPLEFT", 46, -15)
    orderTitle:SetText("ROW ORDER")
    local orderNote = Font(orderPanel, 10, C.muted)
    orderNote:SetPoint("TOPLEFT", orderPanel, "TOPLEFT", 16, -48)
    orderNote:SetText("Move rows up/down. Hidden rows retain their place. Order is saved.")
    local orderClose = Button(orderPanel, "X", 24, function() orderPanel:Hide() end, "close")
    orderClose:SetPoint("TOPRIGHT", orderPanel, "TOPRIGHT", -12, -11)
    orderPanel.rows = {}
    for index = 1, #rows do
        local row = CreateFrame("Frame", nil, orderPanel)
        orderPanel.rows[index] = row
        row:SetPoint("TOPLEFT", orderPanel, "TOPLEFT", 16, -70 - (index - 1) * 25)
        row:SetSize(472, 23)
        Fill(row, "BACKGROUND", index % 2 == 0 and C.cardAlt or C.card):SetAllPoints(row)
        Border(row, C.hairline, "BORDER", 0)
        row.label = Font(row, 10.5, C.text)
        row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.up = Button(row, "Up", 48, function() TCS.MoveRow(row.id, -1) end)
        row.up:SetHeight(19); row.up:SetPoint("RIGHT", row, "RIGHT", -56, 0)
        row.down = Button(row, "Down", 48, function() TCS.MoveRow(row.id, 1) end)
        row.down:SetHeight(19); row.down:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    end
    local orderReset = Button(orderPanel, "Restore default order", 228, TCS.ResetRowOrder)
    orderReset:SetPoint("BOTTOMLEFT", orderPanel, "BOTTOMLEFT", 16, 12)
    local orderDone = Button(orderPanel, "Done", 228, function() orderPanel:Hide() end, "accent")
    orderDone:SetPoint("LEFT", orderReset, "RIGHT", 16, 0)
    orderPanel:Hide()
    UISpecialFrames = UISpecialFrames or {}
    table.insert(UISpecialFrames, "TargetCombatStatsOptions")
    table.insert(UISpecialFrames, "TargetCombatStatsRowOrder")
    panel:Hide()
    TCS.RefreshOptions()
    TCS.RefreshUI()
end
