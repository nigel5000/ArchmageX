-- Paladin HUD Settings console: KillConfirmed-style spell picker + vertical stack controls.
local _, _AMX = ...
local P = _AMX and _AMX.Module and _AMX.Module("PaladinHUD") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local PAGE_SIZE = 12
local panel
local page = 1
local query = ""

local function Label(parent, text, x, y, size, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT_PATH, size or 11, "")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetJustifyH(justify or "LEFT")
    local c = color or P.C.text
    fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    fs:SetText(text or "")
    return fs
end

local function Button(parent, text, x, y, w, h, onClick)
    local C = P.C
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h or 22)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b.bg = P.Fill(b, "BACKGROUND", C.btn)
    b.bg:SetAllPoints()
    b.border = P.Border(b, C.border, 1, "BORDER", 0)
    b.label = b:CreateFontString(nil, "OVERLAY")
    b.label:SetFont(FONT_PATH, 10.5, "")
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label:SetText(text or "")
    b._active = false
    b._hovered = false

    local function Paint()
        local enabled = not b.IsEnabled or b:IsEnabled()
        if not enabled then
            b.bg:SetColorTexture(C.chrome[1], C.chrome[2], C.chrome[3], 0.8)
            b.border:SetColor(C.hairline)
            b.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 1)
        elseif b._active then
            b.bg:SetColorTexture(unpack(b._hovered and C.accentBtnHov or C.accentBtn))
            b.border:SetColor(C.accentEdge)
            b.label:SetTextColor(1, 1, 1, 1)
        else
            b.bg:SetColorTexture(unpack(b._hovered and C.btnHover or C.btn))
            b.border:SetColor(b._hovered and C.accentDim or C.border)
            b.label:SetTextColor(unpack(C.text))
        end
    end
    b.Paint = Paint
    function b:SetActive(on) self._active = on == true; Paint() end
    local origSetEnabled = b.SetEnabled
    function b:SetEnabled(on)
        if origSetEnabled then origSetEnabled(self, on) end
        Paint()
    end
    b:SetScript("OnEnter", function(self) self._hovered = true; Paint() end)
    b:SetScript("OnLeave", function(self) self._hovered = false; Paint() end)
    b:SetScript("OnClick", function(self) if onClick then onClick(self) end end)
    P.OnTheme(Paint)
    Paint()
    return b
end

local function Switch(parent, x, y, onToggle)
    local C = P.C
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(36, 16)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b._checked = false
    b._hovered = false
    b.track = P.Fill(b, "BACKGROUND", C.offTrack)
    b.track:SetAllPoints()
    b.border = P.Border(b, C.offEdge, 1, "BORDER", 0)
    b.thumb = P.Fill(b, "OVERLAY", C.thumbOff, 2)
    b.thumb:SetSize(12, 12)

    local function Paint()
        b.thumb:ClearAllPoints()
        if b._checked then
            b.track:SetColorTexture(unpack(C.onTrack))
            b.border:SetColor(C.onEdge)
            b.thumb:SetColorTexture(unpack(C.thumbOn))
            b.thumb:SetPoint("RIGHT", b, "RIGHT", -2, 0)
        else
            b.track:SetColorTexture(unpack(C.offTrack))
            b.border:SetColor(b._hovered and C.accentDim or C.offEdge)
            b.thumb:SetColorTexture(unpack(C.thumbOff))
            b.thumb:SetPoint("LEFT", b, "LEFT", 2, 0)
        end
    end
    function b:GetChecked() return self._checked == true end
    function b:SetChecked(v) self._checked = v == true; Paint() end
    b:SetScript("OnEnter", function(self) self._hovered = true; Paint() end)
    b:SetScript("OnLeave", function(self) self._hovered = false; Paint() end)
    b:SetScript("OnClick", function(self)
        self:SetChecked(not self._checked)
        if onToggle then onToggle(self) end
    end)
    P.OnTheme(Paint)
    Paint()
    return b
end

local function CreateSpellRow(parent, y)
    local C = P.C
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(352, 36)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    row._selected = false
    row._focused = false
    row._hovered = false

    row.bg = P.Fill(row, "BACKGROUND", C.card)
    row.bg:SetAllPoints()
    row.border = P.Border(row, C.hairline, 1, "BORDER", 0)
    row.accentBar = P.Fill(row, "ARTWORK", C.accent)
    row.accentBar:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
    row.accentBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
    row.accentBar:SetWidth(2)
    row.accentBar:Hide()

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(24, 24)
    row.icon:SetPoint("LEFT", row, "LEFT", 8, 0)
    P.Method(row.icon, "SetTexCoord", 0.08, 0.92, 0.08, 0.92)

    row.name = row:CreateFontString(nil, "OVERLAY")
    row.name:SetFont(FONT_PATH, 11, "")
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 40, -5)
    row.name:SetWidth(214)
    row.name:SetJustifyH("LEFT")
    row.name:SetTextColor(unpack(C.text))

    row.meta = row:CreateFontString(nil, "OVERLAY")
    row.meta:SetFont(FONT_PATH, 9.5, "")
    row.meta:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 40, 5)
    row.meta:SetWidth(214)
    row.meta:SetJustifyH("LEFT")
    row.meta:SetTextColor(unpack(C.muted))

    -- Focus spell pill button (Mode 3 hero pod assignment)
    local fBtn = CreateFrame("Button", nil, row)
    fBtn:SetSize(52, 18)
    fBtn:SetPoint("RIGHT", row, "RIGHT", -32, 0)
    fBtn.bg = P.Fill(fBtn, "BACKGROUND", C.btn)
    fBtn.bg:SetAllPoints()
    fBtn.border = P.Border(fBtn, C.hairline, 1, "BORDER", 0)
    fBtn.label = fBtn:CreateFontString(nil, "OVERLAY")
    fBtn.label:SetFont(FONT_PATH, 9, "")
    fBtn.label:SetPoint("CENTER", fBtn, "CENTER", 0, 0)
    fBtn.label:SetText("Focus")
    fBtn._hovered = false
    row.focusBtn = fBtn

    -- Right checkbox indicator
    row.boxBg = P.Fill(row, "ARTWORK", C.well)
    row.boxBg:SetSize(16, 16)
    row.boxBg:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    row.boxFill = P.Fill(row, "OVERLAY", C.accent, 2)
    row.boxFill:SetSize(10, 10)
    row.boxFill:SetPoint("CENTER", row.boxBg, "CENTER", 0, 0)
    row.boxFill:Hide()

    local function Paint()
        if row._selected then
            row.bg:SetColorTexture(unpack(row._hovered and C.cardHover or C.accentPill))
            row.border:SetColor(C.accentEdge)
            row.accentBar:SetColorTexture(unpack(C.accent))
            row.accentBar:Show()
            row.boxFill:SetColorTexture(unpack(C.accentBright))
            row.boxFill:Show()
        else
            row.bg:SetColorTexture(unpack(row._hovered and C.cardHover or C.card))
            row.border:SetColor(row._hovered and C.accentDim or C.hairline)
            row.accentBar:Hide()
            row.boxFill:Hide()
        end
        if row._focused then
            fBtn.bg:SetColorTexture(unpack(fBtn._hovered and C.accentBtnHov or C.accentBtn))
            fBtn.border:SetColor(C.accentEdge)
            fBtn.label:SetTextColor(1, 1, 1, 1)
            fBtn.label:SetText("Focused")
        else
            fBtn.bg:SetColorTexture(unpack(fBtn._hovered and C.btnHover or C.btn))
            fBtn.border:SetColor(fBtn._hovered and C.accentDim or C.hairline)
            fBtn.label:SetTextColor(unpack(C.muted))
            fBtn.label:SetText("Focus")
        end
    end
    row.SyncVisual = Paint
    row:SetScript("OnEnter", function(self) self._hovered = true; Paint() end)
    row:SetScript("OnLeave", function(self) self._hovered = false; Paint() end)
    row:SetScript("OnClick", function(self)
        if self.key then P.ToggleSpellSelected(self.key) end
    end)
    fBtn:SetScript("OnEnter", function() fBtn._hovered = true; Paint() end)
    fBtn:SetScript("OnLeave", function() fBtn._hovered = false; Paint() end)
    fBtn:SetScript("OnClick", function()
        if row.key then P.ToggleFocusedSpell(row.key) end
    end)
    P.OnTheme(Paint)
    Paint()
    return row
end

local function CreateSelectedChip(parent, x, y, w)
    local C = P.C
    local chip = CreateFrame("Button", nil, parent)
    chip:SetSize(w, 22)
    chip:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    chip.bg = P.Fill(chip, "BACKGROUND", C.accentPill)
    chip.bg:SetAllPoints()
    chip.border = P.Border(chip, C.accentDim, 1, "BORDER", 0)
    chip.label = chip:CreateFontString(nil, "OVERLAY")
    chip.label:SetFont(FONT_PATH, 10, "")
    chip.label:SetPoint("LEFT", chip, "LEFT", 7, 0)
    chip.label:SetPoint("RIGHT", chip, "RIGHT", -18, 0)
    chip.label:SetJustifyH("LEFT")
    chip.label:SetTextColor(unpack(C.text))
    chip.xMark = chip:CreateFontString(nil, "OVERLAY")
    chip.xMark:SetFont(FONT_PATH, 10, "")
    chip.xMark:SetPoint("RIGHT", chip, "RIGHT", -6, 0)
    chip.xMark:SetText("x")
    chip.xMark:SetTextColor(unpack(C.muted))
    chip:SetScript("OnClick", function(self)
        if self.key then P.SetSpellSelected(self.key, false) end
    end)
    P.OnTheme(function()
        chip.bg:SetColorTexture(unpack(C.accentPill))
        chip.border:SetColor(C.accentDim)
    end)
    chip:Hide()
    return chip
end

local function FormatCooldownBadge(sec)
    if not P.Number(sec) or sec <= 1.55 then return nil end
    if sec >= 3600 then return string.format("%.0fh CD", sec / 3600)
    elseif sec >= 60 then return string.format("%.0fm CD", sec / 60)
    end
    return string.format("%.0fs CD", sec)
end

local function FormatFadeSeconds(v)
    if not P.Number(v) or v <= 0 then return "Instant" end
    return string.format("%.2fs", v)
end

local function DrawSpells()
    local db = P.db
    local filtered = {}
    local cdOnly = db.cooldownsOnly == true
    local q = query:lower()
    for _, spell in ipairs(P.spells or {}) do
        local isSel = db.selectedSpells[spell.key] == true
        local hasCD = (spell.baseCooldown or 0) > 1.55 or (db.knownCooldowns[spell.key] or 0) > 1.55
        if (not cdOnly or hasCD or isSel) then
            if q == "" or spell.name:lower():find(q, 1, true) or (spell.group or ""):lower():find(q, 1, true) then
                filtered[#filtered + 1] = spell
            end
        end
    end

    local pages = math.max(1, math.ceil(#filtered / PAGE_SIZE))
    page = math.max(1, math.min(page, pages))
    panel.counter:SetText(page .. " / " .. pages)
    panel.prev:SetEnabled(page > 1)
    panel.next:SetEnabled(page < pages)

    local isPaladin = P.IsPaladin()
    panel.empty:SetShown(#filtered == 0)
    if #filtered == 0 then
        if not isPaladin then
            panel.empty:SetText("Switch to a Paladin to pick spells from your spellbook.\nUse Preview Mode on the right to test and position the HUD.")
        elseif q ~= "" then
            panel.empty:SetText("No matching Paladin spells.")
        elseif cdOnly then
            panel.empty:SetText("No cooldown spells found. Turn off 'Cooldowns Only' to show all spells.")
        else
            panel.empty:SetText("No Paladin spells found in spellbook.")
        end
    end

    for i, row in ipairs(panel.rows) do
        local spell = filtered[(page - 1) * PAGE_SIZE + i]
        row.key = spell and spell.key or nil
        row:SetShown(spell ~= nil)
        if spell then
            row.icon:SetTexture(spell.icon or 134400)
            row.name:SetText(spell.name)
            local cdSec = (db.knownCooldowns[spell.key] or 0) > 1.55 and db.knownCooldowns[spell.key] or spell.baseCooldown
            local cdTxt = FormatCooldownBadge(cdSec)
            local meta = spell.group or ""
            if cdTxt then
                meta = (meta ~= "" and (meta .. "  ·  ") or "") .. cdTxt
            end
            row.meta:SetText(meta)
            row._selected = db.selectedSpells[spell.key] == true
            row._focused = P.Text(db.focusedSpell) and db.focusedSpell == spell.key
            row:SyncVisual()
        end
    end
end

local function RefreshSelectedSummary()
    local selected = P.GetSelectedSpellList()
    panel.selCount:SetText(#selected .. " selected")
    panel.clearAll:SetEnabled(#selected > 0)
    panel.selEmpty:SetShown(#selected == 0)
    for i, chip in ipairs(panel.chips) do
        local key = selected[i]
        chip.key = key
        chip:SetShown(key ~= nil)
        if key then chip.label:SetText(key) end
    end
    local extra = #selected - #panel.chips
    panel.selMore:SetShown(extra > 0)
    if extra > 0 then
        panel.selMore:SetText("+" .. extra .. " more selected in list")
    end
    local fKey = P.db and P.Text(P.db.focusedSpell) and P.db.focusedSpell or ""
    if fKey ~= "" then
        panel.focusedVal:SetText(fKey)
        panel.focusedVal:SetTextColor(unpack(P.C.text))
        panel.clearFocusBtn:SetEnabled(true)
    else
        panel.focusedVal:SetText("None")
        panel.focusedVal:SetTextColor(unpack(P.C.dim))
        panel.clearFocusBtn:SetEnabled(false)
    end
end

local function StackDescription(horiz, alwaysShow, startAtBottom, stackOutward, selectedCount, maxSlots)
    if alwaysShow then
        local dir = horiz
            and (startAtBottom and "Horizontal · Always Show A-Z from Right" or "Horizontal · Always Show A-Z from Left")
            or (startAtBottom and "Vertical · Always Show A-Z from Bottom" or "Vertical · Always Show A-Z from Top")
        if (selectedCount or 0) > (maxSlots or 5) then
            return dir .. " (showing first " .. tostring(maxSlots or 5) .. "; increase Max Slots for more)."
        end
        return dir .. " (ready spells stay visible; active CDs show swipe)."
    end
    if horiz then
        if not startAtBottom and not stackOutward then
            return "Anchor Left · Newest pushes older rightward (Holy Shield -> left, Consecrate -> right)."
        elseif startAtBottom and not stackOutward then
            return "Anchor Right · Newest pushes older leftward (Holy Shield -> right, Consecrate -> left)."
        elseif not startAtBottom and stackOutward then
            return "Anchor Left · Older stays left, newer stacks rightward (Consecrate -> left, Holy Shield -> right)."
        else
            return "Anchor Right · Older stays right, newer stacks leftward (Consecrate -> right, Holy Shield -> left)."
        end
    end
    if not startAtBottom and not stackOutward then
        return "Anchor Top · Newest pushes older downward (Holy Shield -> top, Consecrate -> down)."
    elseif startAtBottom and not stackOutward then
        return "Anchor Bottom · Newest pushes older upward (Holy Shield -> bottom, Consecrate -> up)."
    elseif not startAtBottom and stackOutward then
        return "Anchor Top · Older stays on top, newer stacks downward (Consecrate -> top, Holy Shield -> below)."
    else
        return "Anchor Bottom · Older stays on bottom, newer stacks upward (Consecrate -> bottom, Holy Shield -> above)."
    end
end

function P.RefreshSettings()
    if not panel or not panel:IsShown() or not P.db then return end
    local db = P.db
    panel.cdOnlyBtn:SetActive(db.cooldownsOnly == true)
    panel.cdOnlyBtn.label:SetText(db.cooldownsOnly and "Cooldowns Only: ON" or "Cooldowns Only: OFF")
    DrawSpells()
    RefreshSelectedSummary()

    local horiz = db.horizontalMode == true
    local alwaysShow = db.alwaysShowSpells == true
    local selectedCount = #P.GetSelectedSpellList()
    local viewMode = db.viewMode or 1
    local borderColor = db.podBorderColor or "gold"
    local iconBorder = db.iconBorderStyle or "theme"
    local centered = db.forceCentered == true
    local offset = db.centerOffset or 0

    for m = 1, 3 do
        if panel.viewModeBtns and panel.viewModeBtns[m] then
            panel.viewModeBtns[m]:SetActive(viewMode == m)
        end
    end
    for _, key in ipairs({ "gold", "grey", "theme" }) do
        if panel.borderBtns and panel.borderBtns[key] then
            panel.borderBtns[key]:SetActive(borderColor == key)
        end
    end
    for _, key in ipairs({ "theme", "white", "gunmetal", "hidden" }) do
        if panel.iconBorderBtns and panel.iconBorderBtns[key] then
            panel.iconBorderBtns[key]:SetActive(iconBorder == key)
        end
    end

    panel.enabledSwitch:SetChecked(db.enabled)
    panel.lockedSwitch:SetChecked(db.locked)
    panel.forceCenteredSwitch:SetChecked(centered)
    panel.centerOffsetLabel:SetTextColor(unpack(centered and P.C.text or P.C.dim))
    panel.centerOffsetVal:SetText((offset > 0 and "+" or "") .. tostring(offset) .. "px")
    panel.centerOffsetVal:SetTextColor(unpack(centered and P.C.text or P.C.dim))
    panel.centerOffsetLess:SetEnabled(centered and offset > -600)
    panel.centerOffsetMore:SetEnabled(centered and offset < 600)
    panel.autoHideOOCSwitch:SetChecked(db.autoHideOOC)
    panel.activeOnlySwitch:SetChecked(db.showOnlyWhenActive)
    if db.showOnlyWhenActive then
        panel.autoHideOOCLabel:SetText("Auto-Hide Out of Combat (overridden)")
        panel.autoHideOOCLabel:SetTextColor(unpack(P.C.dim))
    else
        panel.autoHideOOCLabel:SetText("Auto-Hide Out of Combat")
        panel.autoHideOOCLabel:SetTextColor(unpack(P.C.text))
    end

    panel.horizontalSwitch:SetChecked(horiz)
    panel.alwaysShowSwitch:SetChecked(alwaysShow)
    panel.readyGlowSwitch:SetChecked(db.readyGlow)
    if alwaysShow then
        panel.readyGlowLabel:SetText("Subtle Ready-to-Cast Glow")
        panel.readyGlowLabel:SetTextColor(unpack(P.C.text))
    else
        panel.readyGlowLabel:SetText("Subtle Ready-to-Cast Glow (requires Always Show)")
        panel.readyGlowLabel:SetTextColor(unpack(P.C.dim))
    end

    local spacing = db.iconSpacing ~= nil and db.iconSpacing or 4
    if alwaysShow then
        panel.iconSpacingLabel:SetText("Icon Spacing")
        panel.iconSpacingLabel:SetTextColor(unpack(P.C.text))
        panel.iconSpacingVal:SetTextColor(unpack(P.C.text))
    else
        panel.iconSpacingLabel:SetText("Icon Spacing (requires Always Show)")
        panel.iconSpacingLabel:SetTextColor(unpack(P.C.dim))
        panel.iconSpacingVal:SetTextColor(unpack(P.C.dim))
    end
    panel.iconSpacingVal:SetText(tostring(spacing) .. "px")
    panel.iconSpacingLess:SetEnabled(alwaysShow and spacing > 0)
    panel.iconSpacingMore:SetEnabled(alwaysShow and spacing < 20)

    panel.bottomSwitch:SetChecked(db.startAtBottom)
    if alwaysShow then
        panel.bottomLabel:SetText(horiz and "Anchor at Right (A-Z from right)" or "Anchor at Bottom (A-Z from bottom)")
    else
        panel.bottomLabel:SetText(horiz and "Start at Right (push leftward)" or "Start at Bottom (push upward)")
    end

    panel.stackSwitch:SetChecked(db.stackOutward)
    local stackBase
    if horiz then
        stackBase = db.startAtBottom and "Stack Leftward (Keep First in Place)" or "Stack Rightward (Keep First in Place)"
    else
        stackBase = db.startAtBottom and "Stack Upward (Keep First in Place)" or "Stack Downward (Keep First in Place)"
    end
    if alwaysShow then
        panel.stackLabel:SetText(stackBase .. " (CD-only)")
        panel.stackLabel:SetTextColor(unpack(P.C.dim))
    else
        panel.stackLabel:SetText(stackBase)
        panel.stackLabel:SetTextColor(unpack(P.C.text))
    end
    panel.stackHint:SetText(StackDescription(horiz, alwaysShow, db.startAtBottom, db.stackOutward, selectedCount, db.maxSlots))

    panel.maxSlotsVal:SetText(tostring(db.maxSlots))
    panel.maxSlotsLess:SetEnabled(db.maxSlots > 3)
    panel.maxSlotsMore:SetEnabled(db.maxSlots < 10)

    panel.scaleVal:SetText(math.floor(db.scale * 100 + 0.5) .. "%")
    panel.scaleLess:SetEnabled(db.scale > 0.5)
    panel.scaleMore:SetEnabled(db.scale < 2.0)

    local pad = db.buttonPadding or 1
    panel.paddingVal:SetText(tostring(pad) .. "px")
    panel.paddingLess:SetEnabled(pad > 0)
    panel.paddingMore:SetEnabled(pad < 10)

    panel.fadeInVal:SetText(FormatFadeSeconds(db.fadeIn))
    panel.fadeInLess:SetEnabled(db.fadeIn > 0)
    panel.fadeInMore:SetEnabled(db.fadeIn < 2.0)

    panel.fadeOutVal:SetText(FormatFadeSeconds(db.fadeOut))
    panel.fadeOutLess:SetEnabled(db.fadeOut > 0)
    panel.fadeOutMore:SetEnabled(db.fadeOut < 2.0)

    local cdSize = db.cooldownFontSize or 13
    panel.cdSizeVal:SetText(tostring(cdSize) .. "px")
    panel.cdSizeLess:SetEnabled(cdSize > 8)
    panel.cdSizeMore:SetEnabled(cdSize < 24)

    local countSize = db.castCountFontSize or 10
    panel.countSizeVal:SetText(tostring(countSize) .. "px")
    panel.countSizeLess:SetEnabled(countSize > 6)
    panel.countSizeMore:SetEnabled(countSize < 20)

    local hkSize = db.hotkeyFontSize or 10
    panel.hotkeySizeVal:SetText(tostring(hkSize) .. "px")
    panel.hotkeySizeLess:SetEnabled(hkSize > 6)
    panel.hotkeySizeMore:SetEnabled(hkSize < 20)

    panel.previewBtn:SetActive(P.preview == true)
    panel.previewBtn.label:SetText(P.preview and "Preview: ON" or "Preview Mode")
    panel.simCastBtn:SetEnabled(P.preview == true)
end

local function CreateSettingsWindow()
    if panel then return panel end
    local C = P.C
    panel = CreateFrame("Frame", "PaladinHUDSettings", UIParent)
    panel:SetSize(780, 874)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    panel:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(panel) elseif panel.SetToplevel then panel:SetToplevel(true) end
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    panel.bg = P.Fill(panel, "BACKGROUND", { 0.031, 0.035, 0.043, 1.00 })
    panel.bg:SetAllPoints()
    P.Border(panel, C.black, 1, "BORDER", 0)
    P.Border(panel, C.border, 1, "BORDER", 1)

    panel.topStripe = P.Fill(panel, "OVERLAY", C.accent, 2)
    panel.topStripe:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
    panel.topStripe:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -1, -1)
    panel.topStripe:SetHeight(2)

    -- Header bar
    local header = P.Fill(panel, "BACKGROUND", C.chrome, 1)
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -3)
    header:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, -3)
    header:SetHeight(42)
    local headerRule = P.Fill(panel, "BORDER", C.hairline, 2)
    headerRule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerRule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerRule:SetHeight(1)

    local iconSock = CreateFrame("Frame", nil, panel)
    iconSock:SetSize(26, 26)
    iconSock:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -11)
    P.Fill(iconSock, "BACKGROUND", C.black):SetAllPoints()
    local iconBorder = P.Border(iconSock, C.accentDim, 1, "BORDER", 0)
    local iconTex = iconSock:CreateTexture(nil, "ARTWORK")
    iconTex:SetPoint("TOPLEFT", iconSock, "TOPLEFT", 1, -1)
    iconTex:SetPoint("BOTTOMRIGHT", iconSock, "BOTTOMRIGHT", -1, 1)
    iconTex:SetTexture("Interface\\AddOns\\ArchmageX\\Modules\\PaladinHUD\\Icon")
    P.Method(iconTex, "SetTexCoord", 0.04, 0.96, 0.04, 0.96)

    Label(panel, "PALADIN HUD", 48, -14, 14, C.text)
    Label(panel, "v" .. P.version .. "  ·  Active Seal Duration & Stacking Cooldowns", 160, -17, 10, C.muted)

    local closeBtn = Button(panel, "Close", 710, -13, 56, 22, function() panel:Hide() end)
    panel.closeButton = closeBtn

    -- LEFT COLUMN: Spell Selection Card
    local leftCard = CreateFrame("Frame", nil, panel)
    leftCard:SetSize(372, 802)
    leftCard:SetPoint("TOPLEFT", panel, "TOPLEFT", 14, -58)
    P.Fill(leftCard, "BACKGROUND", C.well):SetAllPoints()
    P.Border(leftCard, C.hairline, 1, "BORDER", 0)
    panel.leftCard = leftCard

    Label(leftCard, "PALADIN SPELLS", 12, -12, 11, C.text)
    panel.selCount = Label(leftCard, "0 selected", 260, -12, 10, C.muted, "RIGHT")
    panel.selCount:SetWidth(100)

    -- Search box
    local searchWrap = CreateFrame("Frame", nil, leftCard)
    searchWrap:SetSize(228, 22)
    searchWrap:SetPoint("TOPLEFT", leftCard, "TOPLEFT", 10, -34)
    P.Fill(searchWrap, "BACKGROUND", C.chrome):SetAllPoints()
    local searchBorder = P.Border(searchWrap, C.border, 1, "BORDER", 0)

    local search = CreateFrame("EditBox", nil, searchWrap)
    search:SetPoint("TOPLEFT", searchWrap, "TOPLEFT", 6, -2)
    search:SetPoint("BOTTOMRIGHT", searchWrap, "BOTTOMRIGHT", -22, 2)
    search:SetFont(FONT_PATH, 10.5, "")
    search:SetTextColor(unpack(C.text))
    P.Method(search, "SetAutoFocus", false)
    search:SetScript("OnEditFocusGained", function() searchBorder:SetColor(C.accent) end)
    search:SetScript("OnEditFocusLost", function() searchBorder:SetColor(C.border) end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged", function(self)
        query = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
        page = 1
        DrawSpells()
    end)
    panel.search = search

    local clearSearch = Button(searchWrap, "x", 206, -1, 20, 20, function()
        search:SetText("")
        search:ClearFocus()
    end)
    clearSearch.border:SetColor(C.hairline)

    panel.cdOnlyBtn = Button(leftCard, "Cooldowns Only: ON", 244, -34, 118, 22, function()
        page = 1
        P.SetOption("cooldownsOnly", not P.db.cooldownsOnly)
    end)

    panel.rows = {}
    for i = 1, PAGE_SIZE do
        panel.rows[i] = CreateSpellRow(leftCard, -66 - (i - 1) * 41)
    end

    panel.empty = Label(leftCard, "", 16, -180, 10.5, C.muted, "CENTER")
    panel.empty:SetWidth(340)
    P.Method(panel.empty, "SetWordWrap", true)

    -- Pagination & Quick Select footer
    panel.prev = Button(leftCard, "<", 10, -728, 28, 22, function() page = math.max(1, page - 1); DrawSpells() end)
    panel.counter = Label(leftCard, "1 / 1", 44, -733, 10.5, C.muted, "CENTER")
    panel.counter:SetWidth(64)
    panel.next = Button(leftCard, ">", 114, -728, 28, 22, function() page = page + 1; DrawSpells() end)

    panel.selectAllBtn = Button(leftCard, "Select All CDs", 160, -728, 118, 22, function()
        P.SelectAllCooldownSpells()
    end)
    panel.clearAll = Button(leftCard, "Clear All", 284, -728, 78, 22, function()
        P.ClearSelectedSpells()
    end)

    Label(leftCard, "Click row to track in bar  ·  Click Focus for Mode 3 hero pod.", 12, -766, 9.5, C.dim)

    -- RIGHT COLUMN TOP CARD: Selected Spells + Focused Spell (Mode 3)
    local selCard = CreateFrame("Frame", nil, panel)
    selCard:SetSize(370, 146)
    selCard:SetPoint("TOPLEFT", leftCard, "TOPRIGHT", 10, 0)
    P.Fill(selCard, "BACKGROUND", C.well):SetAllPoints()
    P.Border(selCard, C.hairline, 1, "BORDER", 0)

    Label(selCard, "SELECTED COOLDOWNS", 12, -10, 11, C.text)
    panel.selEmpty = Label(selCard, "Click any Paladin spell on the left to track its cooldown in the bar.", 12, -34, 10, C.muted)
    panel.selEmpty:SetWidth(346)
    P.Method(panel.selEmpty, "SetWordWrap", true)

    panel.chips = {}
    for i = 1, 6 do
        local col = (i - 1) % 2
        local r = math.floor((i - 1) / 2)
        panel.chips[i] = CreateSelectedChip(selCard, 12 + col * 176, -30 - r * 25, 170)
    end
    panel.selMore = Label(selCard, "", 12, -104, 9.5, C.muted)

    local selRule = P.Fill(selCard, "BORDER", C.hairline, 2)
    selRule:SetPoint("TOPLEFT", selCard, "TOPLEFT", 12, -118)
    selRule:SetPoint("TOPRIGHT", selCard, "TOPRIGHT", -12, -118)
    selRule:SetHeight(1)

    Label(selCard, "Focused (Mode 3):", 12, -125, 10, C.muted)
    panel.focusedVal = Label(selCard, "None", 120, -125, 10.5, C.dim)
    panel.focusedVal:SetWidth(182)
    panel.clearFocusBtn = Button(selCard, "Clear", 310, -122, 48, 18, function()
        P.SetFocusedSpell("")
    end)

    -- RIGHT COLUMN BOTTOM CARD: HUD Layout, View Modes & Behavior
    local optCard = CreateFrame("Frame", nil, panel)
    optCard:SetSize(370, 646)
    optCard:SetPoint("TOPLEFT", selCard, "BOTTOMLEFT", 0, -10)
    P.Fill(optCard, "BACKGROUND", C.well):SetAllPoints()
    P.Border(optCard, C.hairline, 1, "BORDER", 0)

    Label(optCard, "HUD LAYOUT & VIEW MODE", 12, -10, 11, C.text)

    -- View Mode selector (Mode 1 / Mode 2 / Mode 3)
    Label(optCard, "View Mode", 12, -33, 10.5, C.text)
    panel.viewModeBtns = {}
    for m = 1, 3 do
        panel.viewModeBtns[m] = Button(optCard, "Mode " .. m, 130 + (m - 1) * 76, -30, 72, 20, function()
            P.SetOption("viewMode", m)
        end)
    end

    -- Pod Border Color selector (Gold / Grey / Theme)
    Label(optCard, "Pod Border", 12, -57, 10.5, C.text)
    panel.borderBtns = {}
    for idx, spec in ipairs({ { "gold", "Gold" }, { "grey", "Grey" }, { "theme", "Theme" } }) do
        panel.borderBtns[spec[1]] = Button(optCard, spec[2], 130 + (idx - 1) * 76, -54, 72, 20, function()
            P.SetOption("podBorderColor", spec[1])
        end)
    end

    -- Center Icon Border selector (Theme / White / Gunmetal / Hidden)
    Label(optCard, "Icon Border", 12, -81, 10.5, C.text)
    panel.iconBorderBtns = {}
    for idx, spec in ipairs({ { "theme", "Theme" }, { "white", "White" }, { "gunmetal", "Gunmetal" }, { "hidden", "Hidden" } }) do
        local btn = Button(optCard, spec[2], 97 + (idx - 1) * 65, -78, 62, 20, function()
            P.SetOption("iconBorderStyle", spec[1])
        end)
        btn.label:SetFont(FONT_PATH, 10, "")
        panel.iconBorderBtns[spec[1]] = btn
    end

    local modeRule = P.Fill(optCard, "BORDER", C.hairline, 2)
    modeRule:SetPoint("TOPLEFT", optCard, "TOPLEFT", 12, -104)
    modeRule:SetPoint("TOPRIGHT", optCard, "TOPRIGHT", -12, -104)
    modeRule:SetHeight(1)

    panel.enabledSwitch = Switch(optCard, 12, -112, function(self) P.SetOption("enabled", self:GetChecked()) end)
    Label(optCard, "Enable Paladin HUD", 56, -113, 10.5, C.text)

    panel.lockedSwitch = Switch(optCard, 12, -133, function(self) P.SetOption("locked", self:GetChecked()) end)
    Label(optCard, "Lock Position (click-through when locked)", 56, -134, 10.5, C.text)

    panel.forceCenteredSwitch = Switch(optCard, 12, -154, function(self) P.SetOption("forceCentered", self:GetChecked()) end)
    Label(optCard, "Force Horizontally Centered (vertical drag)", 56, -155, 10.5, C.text)

    panel.centerOffsetLabel = Label(optCard, "Center X Offset (5px ticks)", 26, -178, 10, C.dim)
    panel.centerOffsetLess = Button(optCard, "-", 238, -175, 26, 19, function() P.SetOption("centerOffset", (P.db.centerOffset or 0) - 5) end)
    panel.centerOffsetVal = Label(optCard, "0px", 268, -178, 10, C.dim, "CENTER")
    panel.centerOffsetVal:SetWidth(56)
    panel.centerOffsetMore = Button(optCard, "+", 328, -175, 26, 19, function() P.SetOption("centerOffset", (P.db.centerOffset or 0) + 5) end)

    panel.autoHideOOCSwitch = Switch(optCard, 12, -200, function(self) P.SetOption("autoHideOOC", self:GetChecked()) end)
    panel.autoHideOOCLabel = Label(optCard, "Auto-Hide Out of Combat", 56, -201, 10.5, C.text)

    panel.activeOnlySwitch = Switch(optCard, 12, -221, function(self) P.SetOption("showOnlyWhenActive", self:GetChecked()) end)
    Label(optCard, "Show Only When Seal or CD Active", 56, -222, 10.5, C.text)

    panel.horizontalSwitch = Switch(optCard, 12, -242, function(self) P.SetOption("horizontalMode", self:GetChecked()) end)
    Label(optCard, "Horizontal Mode (Seal on Left)", 56, -243, 10.5, C.text)

    panel.alwaysShowSwitch = Switch(optCard, 12, -263, function(self) P.SetOption("alwaysShowSpells", self:GetChecked()) end)
    Label(optCard, "Always Show Selected Spells (A-Z)", 56, -264, 10.5, C.text)

    panel.readyGlowSwitch = Switch(optCard, 26, -284, function(self) P.SetOption("readyGlow", self:GetChecked()) end)
    panel.readyGlowLabel = Label(optCard, "Subtle Ready-to-Cast Glow", 70, -285, 10, C.dim)

    panel.iconSpacingLabel = Label(optCard, "Icon Spacing", 26, -308, 10, C.dim)
    panel.iconSpacingLess = Button(optCard, "-", 238, -305, 26, 19, function() P.SetOption("iconSpacing", (P.db.iconSpacing ~= nil and P.db.iconSpacing or 4) - 1) end)
    panel.iconSpacingVal = Label(optCard, "4px", 268, -308, 10, C.dim, "CENTER")
    panel.iconSpacingVal:SetWidth(56)
    panel.iconSpacingMore = Button(optCard, "+", 328, -305, 26, 19, function() P.SetOption("iconSpacing", (P.db.iconSpacing ~= nil and P.db.iconSpacing or 4) + 1) end)

    local optRule = P.Fill(optCard, "BORDER", C.hairline, 2)
    optRule:SetPoint("TOPLEFT", optCard, "TOPLEFT", 12, -330)
    optRule:SetPoint("TOPRIGHT", optCard, "TOPRIGHT", -12, -330)
    optRule:SetHeight(1)

    panel.bottomSwitch = Switch(optCard, 12, -337, function(self) P.SetOption("startAtBottom", self:GetChecked()) end)
    panel.bottomLabel = Label(optCard, "Start at Bottom (push upward)", 56, -338, 10.5, C.text)

    panel.stackSwitch = Switch(optCard, 12, -358, function(self) P.SetOption("stackOutward", self:GetChecked()) end)
    panel.stackLabel = Label(optCard, "Stack Downward (Keep First in Place)", 56, -359, 10.5, C.text)

    panel.stackHint = Label(optCard, "", 12, -379, 9.5, C.muted)
    panel.stackHint:SetWidth(346)
    P.Method(panel.stackHint, "SetWordWrap", true)

    -- Max Cooldown Slots stepper
    Label(optCard, "Max Cooldown Slots", 12, -412, 10.5, C.text)
    panel.maxSlotsLess = Button(optCard, "-", 238, -409, 26, 20, function() P.SetOption("maxSlots", P.db.maxSlots - 1) end)
    panel.maxSlotsVal = Label(optCard, "5", 268, -413, 10.5, C.text, "CENTER")
    panel.maxSlotsVal:SetWidth(56)
    panel.maxSlotsMore = Button(optCard, "+", 328, -409, 26, 20, function() P.SetOption("maxSlots", P.db.maxSlots + 1) end)

    -- HUD Scale stepper
    Label(optCard, "HUD Scale", 12, -435, 10.5, C.text)
    panel.scaleLess = Button(optCard, "-", 238, -432, 26, 20, function() P.SetOption("scale", P.db.scale - 0.05) end)
    panel.scaleVal = Label(optCard, "100%", 268, -436, 10.5, C.text, "CENTER")
    panel.scaleVal:SetWidth(56)
    panel.scaleMore = Button(optCard, "+", 328, -432, 26, 20, function() P.SetOption("scale", P.db.scale + 0.05) end)

    -- Button Padding stepper (0-10px clear gap inside subframe border)
    Label(optCard, "Button Padding", 12, -458, 10.5, C.text)
    panel.paddingLess = Button(optCard, "-", 238, -455, 26, 20, function() P.SetOption("buttonPadding", (P.db.buttonPadding or 1) - 1) end)
    panel.paddingVal = Label(optCard, "1px", 268, -459, 10.5, C.text, "CENTER")
    panel.paddingVal:SetWidth(56)
    panel.paddingMore = Button(optCard, "+", 328, -455, 26, 20, function() P.SetOption("buttonPadding", (P.db.buttonPadding or 1) + 1) end)

    -- Fade-In Duration stepper (0 = instant)
    Label(optCard, "Fade-In Time", 12, -481, 10.5, C.text)
    panel.fadeInLess = Button(optCard, "-", 238, -478, 26, 20, function() P.SetOption("fadeIn", P.db.fadeIn - 0.05) end)
    panel.fadeInVal = Label(optCard, "0.20s", 268, -482, 10.5, C.text, "CENTER")
    panel.fadeInVal:SetWidth(56)
    panel.fadeInMore = Button(optCard, "+", 328, -478, 26, 20, function() P.SetOption("fadeIn", P.db.fadeIn + 0.05) end)

    -- Fade-Out Duration stepper (0 = instant)
    Label(optCard, "Fade-Out Time", 12, -504, 10.5, C.text)
    panel.fadeOutLess = Button(optCard, "-", 238, -501, 26, 20, function() P.SetOption("fadeOut", P.db.fadeOut - 0.05) end)
    panel.fadeOutVal = Label(optCard, "0.20s", 268, -505, 10.5, C.text, "CENTER")
    panel.fadeOutVal:SetWidth(56)
    panel.fadeOutMore = Button(optCard, "+", 328, -501, 26, 20, function() P.SetOption("fadeOut", P.db.fadeOut + 0.05) end)

    local textRule = P.Fill(optCard, "BORDER", C.hairline, 2)
    textRule:SetPoint("TOPLEFT", optCard, "TOPLEFT", 12, -525)
    textRule:SetPoint("TOPRIGHT", optCard, "TOPRIGHT", -12, -525)
    textRule:SetHeight(1)

    -- Cooldown / Seal Timer Text Size stepper (8-24px, default 13px)
    Label(optCard, "Cooldown Text Size", 12, -533, 10.5, C.text)
    panel.cdSizeLess = Button(optCard, "-", 238, -530, 26, 20, function() P.SetOption("cooldownFontSize", (P.db.cooldownFontSize or 13) - 1) end)
    panel.cdSizeVal = Label(optCard, "13px", 268, -534, 10.5, C.text, "CENTER")
    panel.cdSizeVal:SetWidth(56)
    panel.cdSizeMore = Button(optCard, "+", 328, -530, 26, 20, function() P.SetOption("cooldownFontSize", (P.db.cooldownFontSize or 13) + 1) end)

    -- Power Cast Count Text Size stepper (6-20px, default 10px)
    Label(optCard, "Cast Count Text Size", 12, -556, 10.5, C.text)
    panel.countSizeLess = Button(optCard, "-", 238, -553, 26, 20, function() P.SetOption("castCountFontSize", (P.db.castCountFontSize or 10) - 1) end)
    panel.countSizeVal = Label(optCard, "10px", 268, -557, 10.5, C.text, "CENTER")
    panel.countSizeVal:SetWidth(56)
    panel.countSizeMore = Button(optCard, "+", 328, -553, 26, 20, function() P.SetOption("castCountFontSize", (P.db.castCountFontSize or 10) + 1) end)

    -- Hotkey Text Size stepper (6-20px, default 10px)
    Label(optCard, "Hotkey Text Size", 12, -579, 10.5, C.text)
    panel.hotkeySizeLess = Button(optCard, "-", 238, -576, 26, 20, function() P.SetOption("hotkeyFontSize", (P.db.hotkeyFontSize or 10) - 1) end)
    panel.hotkeySizeVal = Label(optCard, "10px", 268, -580, 10.5, C.text, "CENTER")
    panel.hotkeySizeVal:SetWidth(56)
    panel.hotkeySizeMore = Button(optCard, "+", 328, -576, 26, 20, function() P.SetOption("hotkeyFontSize", (P.db.hotkeyFontSize or 10) + 1) end)

    -- Action buttons row
    panel.previewBtn = Button(optCard, "Preview Mode", 12, -604, 114, 24, function()
        P.SetPreview(not P.preview)
    end)
    panel.simCastBtn = Button(optCard, "Simulate Cast", 132, -604, 112, 24, function()
        P.SimulatePreviewCast()
    end)
    panel.resetPosBtn = Button(optCard, "Reset Pos", 250, -604, 108, 24, function()
        P.ResetPosition()
    end)

    local mapHint = Label(optCard, "Hides behind fullscreen World Map · Set fade to 0s for instant.", 12, -631, 9, C.dim)
    mapHint:SetWidth(346)
    P.Method(mapHint, "SetWordWrap", true)

    P.OnTheme(function()
        panel.topStripe:SetColorTexture(unpack(C.accent))
        iconBorder:SetColor(C.accentDim)
    end)

    panel:SetScript("OnHide", function()
        if P.preview then P.SetPreview(false) end
    end)

    if UISpecialFrames then
        UISpecialFrames[#UISpecialFrames + 1] = "PaladinHUDSettings"
    end
    panel:Hide()
    P.settingsPanel = panel
    return panel
end

function P.OpenSettings()
    if not P.db then return end
    P.RebuildSpellbook()
    local f = CreateSettingsWindow()
    f:Show()
    P.Method(f, "Raise")
    P.RefreshSettings()
end
