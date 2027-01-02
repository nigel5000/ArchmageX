local ADDON, _AMX = ...; local R = _AMX and _AMX.Module and _AMX.Module("RollManager") or _AMX
local floor, max, min = math.floor, math.max, math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

-- SpaceX / Tesla Roadster Flight Deck Palette (canonical Forged Obsidian + vibrant roll options)
local C = {
    bg      = { 0.028, 0.032, 0.041, 1.00 }, -- #07080A canonical obsidian hull
    hdr     = { 0.048, 0.054, 0.068, 1.00 }, -- #0C0E11 canonical chrome header
    panel   = { 0.038, 0.043, 0.054, 0.98 }, -- #0A0B0E deep section card / summary panel
    card    = { 0.046, 0.052, 0.064, 0.98 }, -- #0C0D10 canonical card surface
    cardHov = { 0.082, 0.082, 0.100, 1.00 }, -- #15151A subtle obsidian hover
    cardSel = { 0.088, 0.082, 0.104, 1.00 }, -- #16151B selected card
    well    = { 0.018, 0.021, 0.028, 1.00 }, -- #050507 canonical recessed scroll well
    btn     = { 0.098, 0.106, 0.128, 1.00 }, -- #191B21 canonical flat button
    btnHov  = { 0.160, 0.142, 0.162, 1.00 }, -- #292429 canonical button hover
    border  = { 0.188, 0.206, 0.244, 0.96 }, -- #30353E canonical gunmetal hairline
    borderHi= { 0.290, 0.320, 0.380, 1.00 },
    text    = { 0.945, 0.957, 0.973 },
    sub     = { 0.600, 0.635, 0.695 },
    muted   = { 0.440, 0.472, 0.532 },
    -- Vibrant Semantic Roll Colors (high-saturation, WCAG AA+ contrast on dark obsidian)
    needBg  = { 0.035, 0.185, 0.088, 1.00 },
    needHov = { 0.060, 0.295, 0.140, 1.00 },
    needBrd = { 0.100, 0.920, 0.380, 1.00 },
    needTxt = { 0.160, 1.000, 0.420 },       -- #29FF6B vivid electric emerald
    greedBg = { 0.030, 0.155, 0.260, 1.00 },
    greedHov= { 0.055, 0.255, 0.415, 1.00 },
    greedBrd= { 0.080, 0.780, 1.000, 1.00 }, -- preserves greedBrd[3] > greedBrd[1]
    greedTxt= { 0.180, 0.860, 1.000 },       -- #2EDBFF vivid electric cyan
    passBg  = { 0.220, 0.038, 0.048, 1.00 },
    passHov = { 0.360, 0.064, 0.080, 1.00 },
    passBrd = { 1.000, 0.200, 0.240, 1.00 },
    passTxt = { 1.000, 0.340, 0.360 },       -- #FF575C vivid crimson
    deBg    = { 0.145, 0.050, 0.255, 1.00 },
    deHov   = { 0.240, 0.088, 0.410, 1.00 },
    deBrd   = { 0.740, 0.320, 1.000, 1.00 },
    deTxt   = { 0.800, 0.460, 1.000 },       -- #CC75FF vivid arcane violet
    waitTxt = { 1.000, 0.760, 0.140 },       -- #FFC224 vivid amber-gold
    winBg   = { 0.200, 0.150, 0.036, 0.94 },
    winBrd  = { 1.000, 0.820, 0.200, 1.00 },
    bopBg   = { 0.240, 0.040, 0.062, 0.96 },
    bopBrd  = { 1.000, 0.220, 0.280, 0.96 },
    bopTxt  = { 1.000, 0.340, 0.380 },       -- #FF5761 vivid crimson BoP
    disBg   = { 0.040, 0.045, 0.056, 0.90 },
    disBrd  = { 0.145, 0.160, 0.195, 0.75 },
    disTxt  = { 0.360, 0.400, 0.460 },
}
R.C = C

local QUALITY_RGB = {
    [0] = { 0.62, 0.62, 0.62 },
    [1] = { 0.95, 0.95, 0.95 },
    [2] = { 0.12, 1.00, 0.00 },
    [3] = { 0.18, 0.58, 1.00 },
    [4] = { 0.72, 0.36, 0.98 },
    [5] = { 1.00, 0.55, 0.12 },
}

local CLASS_FALLBACK = {
    WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 },
    HUNTER  = { 0.67, 0.83, 0.45 }, ROGUE   = { 1.00, 0.96, 0.41 },
    PRIEST  = { 0.95, 0.95, 0.95 }, SHAMAN  = { 0.00, 0.44, 0.87 },
    MAGE    = { 0.25, 0.78, 0.92 }, WARLOCK = { 0.53, 0.53, 0.93 },
    DRUID   = { 1.00, 0.49, 0.04 },
}

local DEFAULT_ACCENT = { r = 0.910, g = 0.129, b = 0.153 }
local function Clamp01(v) return max(0, min(1, v)) end

local function Theme()
    local r, g, b = DEFAULT_ACCENT.r, DEFAULT_ACCENT.g, DEFAULT_ACCENT.b
    local hub = _G.ArchmageX
    if hub and type(hub.GetActiveTheme) == "function" then
        local ok, t = pcall(hub.GetActiveTheme, hub)
        if ok and type(t) == "table" and type(t.r) == "number" and type(t.g) == "number" and type(t.b) == "number" then
            r, g, b = t.r, t.g, t.b
        end
    end
    local br, bg, bb = Clamp01(r * 1.12 + 0.15), Clamp01(g * 1.12 + 0.15), Clamp01(b * 1.12 + 0.15)
    return {
        accent     = { r, g, b },
        accentDark = { Clamp01(r * 0.60), Clamp01(g * 0.60), Clamp01(b * 0.60) },
        accentDim  = { Clamp01(0.030 + r * 0.225), Clamp01(0.030 + g * 0.225), Clamp01(0.040 + b * 0.225) },
        accentPill = { Clamp01(0.030 + r * 0.150), Clamp01(0.030 + g * 0.150), Clamp01(0.040 + b * 0.150) },
        accentEdge = { Clamp01(r * 0.79), Clamp01(g * 0.79), Clamp01(b * 0.79) },
        accentGlow = { Clamp01(r * 1.06 + 0.04), Clamp01(g * 1.06 + 0.04), Clamp01(b * 1.06 + 0.04) },
        accentHi   = { br, bg, bb },
    }
end

local function ClassRGB(token)
    if R.db and not R.db.classColorNames then
        return C.text[1], C.text[2], C.text[3]
    end
    local tbl = _G.RAID_CLASS_COLORS
    if type(tbl) == "table" and token and tbl[token] then
        local c = tbl[token]
        return c.r or 0.9, c.g or 0.9, c.b or 0.9
    end
    local fb = token and CLASS_FALLBACK[token]
    if fb then return fb[1], fb[2], fb[3] end
    return C.text[1], C.text[2], C.text[3]
end

local function QualityRGB(q)
    local c = QUALITY_RGB[q or 1] or QUALITY_RGB[1]
    return c[1], c[2], c[3]
end

-- Pure procedural Flight Deck primitives (no Blizzard templates)
local function Solid(parent, r, g, b, a, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetTexture(WHITE)
    t:SetVertexColor(r, g, b, a == nil and 1 or a)
    return t
end

local function Border(parent, r, g, b, a)
    local bdr = {}
    local function line(p1, p2, w, h)
        local t = Solid(parent, r, g, b, a, "BORDER", 1)
        t:SetPoint(p1, parent, p1, 0, 0)
        t:SetPoint(p2, parent, p2, 0, 0)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
        return t
    end
    bdr.top = line("TOPLEFT", "TOPRIGHT", nil, 1)
    bdr.bot = line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    bdr.left = line("TOPLEFT", "BOTTOMLEFT", 1, nil)
    bdr.right = line("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
    function bdr:SetColor(cr, cg, cb, ca)
        self.top:SetVertexColor(cr, cg, cb, ca or 1)
        self.bot:SetVertexColor(cr, cg, cb, ca or 1)
        self.left:SetVertexColor(cr, cg, cb, ca or 1)
        self.right:SetVertexColor(cr, cg, cb, ca or 1)
    end
    return bdr
end

local function Label(parent, size, r, g, b, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size or 12, "")
    fs:SetTextColor(r or C.text[1], g or C.text[2], b or C.text[3])
    fs:SetJustifyH(justify or "LEFT")
    fs:SetShadowColor(0, 0, 0, 0.85)
    fs:SetShadowOffset(1, -1)
    return fs
end

local function FlatButton(parent, w, h, text, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.bg = Solid(b, C.btn[1], C.btn[2], C.btn[3], C.btn[4])
    b.bg:SetAllPoints()
    b.bdr = Border(b, C.border[1], C.border[2], C.border[3], 0.95)
    b.txt = Label(b, 11, C.text[1], C.text[2], C.text[3], "CENTER")
    b.txt:SetPoint("CENTER")
    b.txt:SetText(text or "")
    b._active = false
    b:SetScript("OnEnter", function(self)
        if self._active then return end
        self.bg:SetVertexColor(C.btnHov[1], C.btnHov[2], C.btnHov[3], 1)
        self.bdr:SetColor(C.borderHi[1], C.borderHi[2], C.borderHi[3], 1)
    end)
    b:SetScript("OnLeave", function(self)
        if self._active then return end
        self.bg:SetVertexColor(C.btn[1], C.btn[2], C.btn[3], 1)
        self.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.95)
    end)
    b:SetScript("OnClick", function(self, btn)
        if onClick then onClick(self, btn) end
    end)
    function b:SetActive(flag)
        self._active = flag == true
        local t = Theme()
        if self._active then
            self.bg:SetVertexColor(t.accentDim[1], t.accentDim[2], t.accentDim[3], 1)
            self.bdr:SetColor(t.accent[1], t.accent[2], t.accent[3], 1)
            self.txt:SetTextColor(1, 1, 1)
        else
            self.bg:SetVertexColor(C.btn[1], C.btn[2], C.btn[3], 1)
            self.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.95)
            self.txt:SetTextColor(C.text[1], C.text[2], C.text[3])
        end
    end
    return b
end

local function RollActionButton(parent, w, h, label, bgCol, hovCol, brdCol, txtCol, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.bg = Solid(b, bgCol[1], bgCol[2], bgCol[3], bgCol[4])
    b.bg:SetAllPoints()
    b.bdr = Border(b, brdCol[1], brdCol[2], brdCol[3], brdCol[4])
    b.topGlow = Solid(b, brdCol[1], brdCol[2], brdCol[3], 0.25, "ARTWORK", 1)
    b.topGlow:SetPoint("TOPLEFT", 1, -1)
    b.topGlow:SetPoint("TOPRIGHT", -1, -1)
    b.topGlow:SetHeight(2)
    b.txt = Label(b, 12, txtCol[1], txtCol[2], txtCol[3], "CENTER")
    b.txt:SetPoint("CENTER")
    b.txt:SetText(label)
    b._enabled = true
    b._bg, b._hov, b._brd, b._txt = bgCol, hovCol, brdCol, txtCol
    b:SetScript("OnEnter", function(self)
        if self._enabled then
            self.bg:SetVertexColor(self._hov[1], self._hov[2], self._hov[3], 1)
            self.txt:SetTextColor(1, 1, 1)
        elseif self._reason and GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(tostring(self._reason), 1, 0.35, 0.35)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        if GameTooltip then GameTooltip:Hide() end
        if self._enabled then
            self.bg:SetVertexColor(self._bg[1], self._bg[2], self._bg[3], 1)
            self.txt:SetTextColor(self._txt[1], self._txt[2], self._txt[3])
        end
    end)
    b:SetScript("OnClick", function(self)
        if self._enabled and onClick then onClick(self) end
    end)
    function b:SetRollEnabled(flag, reason)
        self._enabled = flag == true
        self._reason = reason
        if self._enabled then
            self.bg:SetVertexColor(self._bg[1], self._bg[2], self._bg[3], 1)
            self.bdr:SetColor(self._brd[1], self._brd[2], self._brd[3], 1)
            self.topGlow:Show()
            self.txt:SetTextColor(self._txt[1], self._txt[2], self._txt[3])
        else
            self.bg:SetVertexColor(C.disBg[1], C.disBg[2], C.disBg[3], 0.9)
            self.bdr:SetColor(C.disBrd[1], C.disBrd[2], C.disBrd[3], 0.7)
            self.topGlow:Hide()
            self.txt:SetTextColor(C.disTxt[1], C.disTxt[2], C.disTxt[3])
        end
    end
    return b
end

local function CreateScrollWell(parent)
    local well = CreateFrame("Frame", nil, parent)
    well.bg = Solid(well, C.well[1], C.well[2], C.well[3], C.well[4])
    well.bg:SetAllPoints()
    well.bdr = Border(well, C.border[1], C.border[2], C.border[3], 0.9)

    local sf = CreateFrame("ScrollFrame", nil, well)
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -12, 6)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(1, 1)
    sf:SetScrollChild(child)

    local track = Solid(well, 0.047, 0.051, 0.063, 0.95, "ARTWORK", 1)
    track:SetPoint("TOPRIGHT", -3, -6)
    track:SetPoint("BOTTOMRIGHT", -3, 6)
    track:SetWidth(4)

    local thumb = Solid(well, 0.36, 0.42, 0.52, 0.95, "OVERLAY", 1)
    thumb:SetPoint("TOPRIGHT", -3, -6)
    thumb:SetWidth(4)
    thumb:SetHeight(40)
    thumb:Hide()

    well.scrollFrame = sf
    well.content = child
    well.thumb = thumb
    well._maxScroll = 0

    function well:UpdateScroll(contentHeight)
        local viewW = max(60, sf:GetWidth() or 300)
        local viewH = max(60, sf:GetHeight() or 300)
        contentHeight = max(viewH, contentHeight or viewH)
        child:SetWidth(viewW)
        child:SetHeight(contentHeight)
        local maxS = max(0, contentHeight - viewH)
        self._maxScroll = maxS
        local cur = min(maxS, max(0, sf:GetVerticalScroll() or 0))
        sf:SetVerticalScroll(cur)
        if maxS > 1 then
            local trackH = max(24, viewH)
            local thumbH = max(24, floor(trackH * (viewH / contentHeight)))
            local ratio = cur / maxS
            local offset = floor((trackH - thumbH) * ratio)
            thumb:SetHeight(thumbH)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", well, "TOPRIGHT", -3, -6 - offset)
            thumb:Show()
        else
            thumb:Hide()
        end
    end

    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(_, delta)
        local step = 44
        local cur = sf:GetVerticalScroll() or 0
        local nxt = min(well._maxScroll or 0, max(0, cur - delta * step))
        sf:SetVerticalScroll(nxt)
        well:UpdateScroll(child:GetHeight())
    end)
    return well
end

local function CreateShellWindow(globalName, w, h, titleText, badgeText)
    local f = CreateFrame("Frame", globalName, UIParent)
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if (R.db and R.db.locked) or self._resizing then return end
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if self == R.mainFrame and R.db then
            local pt, _, _, x, y = self:GetPoint()
            if pt then
                R.db.point = pt
                R.db.x = floor((x or 0) + 0.5)
                R.db.y = floor((y or 0) + 0.5)
            end
        end
    end)
    f:Hide()

    f.bg = Solid(f, C.bg[1], C.bg[2], C.bg[3], C.bg[4])
    f.bg:SetAllPoints()
    f.bdr = Border(f, C.border[1], C.border[2], C.border[3], 1)

    local t = Theme()
    f.topRail = Solid(f, t.accent[1], t.accent[2], t.accent[3], 1, "OVERLAY", 2)
    f.topRail:SetPoint("TOPLEFT", 0, 0)
    f.topRail:SetPoint("TOPRIGHT", 0, 0)
    f.topRail:SetHeight(2)

    local hdr = CreateFrame("Frame", nil, f)
    hdr:SetPoint("TOPLEFT", 1, -2)
    hdr:SetPoint("TOPRIGHT", -1, -2)
    hdr:SetHeight(46)
    hdr.bg = Solid(hdr, C.hdr[1], C.hdr[2], C.hdr[3], 1)
    hdr.bg:SetAllPoints()
    hdr.div = Solid(hdr, C.border[1], C.border[2], C.border[3], 0.95, "BORDER", 1)
    hdr.div:SetPoint("BOTTOMLEFT", 0, 0)
    hdr.div:SetPoint("BOTTOMRIGHT", 0, 0)
    hdr.div:SetHeight(1)
    f.header = hdr

    local iconBox = CreateFrame("Frame", nil, hdr)
    iconBox:SetSize(30, 30)
    iconBox:SetPoint("LEFT", 12, 0)
    iconBox.bdr = Border(iconBox, t.accent[1], t.accent[2], t.accent[3], 0.9)
    local iconTex = iconBox:CreateTexture(nil, "ARTWORK")
    iconTex:SetPoint("TOPLEFT", 1, -1)
    iconTex:SetPoint("BOTTOMRIGHT", -1, 1)
    iconTex:SetTexture(R.icon)
    iconTex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    f.iconBox = iconBox

    local title = Label(hdr, 14, C.text[1], C.text[2], C.text[3], "LEFT")
    title:SetPoint("LEFT", iconBox, "RIGHT", 10, 0)
    title:SetText(titleText)
    f.titleText = title

    local pill = CreateFrame("Frame", nil, hdr)
    pill:SetSize(56, 18)
    pill:SetPoint("LEFT", title, "RIGHT", 10, 0)
    pill.bg = Solid(pill, t.accentPill[1], t.accentPill[2], t.accentPill[3], 1)
    pill.bg:SetAllPoints()
    pill.bdr = Border(pill, t.accentEdge[1], t.accentEdge[2], t.accentEdge[3], 0.95)
    pill.txt = Label(pill, 10, t.accentHi[1], t.accentHi[2], t.accentHi[3], "CENTER")
    pill.txt:SetPoint("CENTER")
    pill.txt:SetText(badgeText or ("v" .. R.version))
    f.versionPill = pill

    local closeBtn = FlatButton(hdr, 26, 24, "X", function() f:Hide() end)
    closeBtn:SetPoint("RIGHT", -12, 0)
    f.closeBtn = closeBtn

    if type(UISpecialFrames) == "table" and globalName then
        local exists = false
        for _, n in ipairs(UISpecialFrames) do
            if n == globalName then exists = true; break end
        end
        if not exists then UISpecialFrames[#UISpecialFrames + 1] = globalName end
    end
    return f
end

local function SyncEscapeState()
    if type(UISpecialFrames) ~= "table" then return end
    local names = { "ArchmageXRollManager", "ArchmageXRollManagerHistory", "ArchmageXRollManagerSettings", "ArchmageXRollManagerAutopass", "ArchmageXRollManagerAutogreed", "ArchmageXRollManagerClearConfirm" }
    local allow = not R.db or R.db.escapeCloses ~= false
    for _, target in ipairs(names) do
        local idx = nil
        for i, n in ipairs(UISpecialFrames) do
            if n == target then idx = i; break end
        end
        if allow and not idx then
            UISpecialFrames[#UISpecialFrames + 1] = target
        elseif not allow and idx then
            table.remove(UISpecialFrames, idx)
        end
    end
end

local function FormatStatusLabel(status, roll, isWinner)
    if isWinner then
        local tag = status == "NEED" and "NEED" or (status == "GREED" and "GREED" or (status == "DE" and "DE" or "WON"))
        return roll and (tag .. " " .. roll) or "WINNER"
    end
    if status == "NEED" then return roll and ("NEED " .. roll) or "NEED" end
    if status == "GREED" then return roll and ("GREED " .. roll) or "GREED" end
    if status == "DE" then return roll and ("DE " .. roll) or "DISENCHANT" end
    if status == "PASS" then return "Passed" end
    return "Waiting..."
end

local function StatusBadgeStyle(status, isWinner)
    if isWinner then
        return "W", 1.00, 0.95, 0.65, C.winBg
    elseif status == "NEED" then
        return "N", C.needTxt[1], C.needTxt[2], C.needTxt[3], C.needBg
    elseif status == "GREED" then
        return "G", C.greedTxt[1], C.greedTxt[2], C.greedTxt[3], C.greedBg
    elseif status == "DE" then
        return "D", C.deTxt[1], C.deTxt[2], C.deTxt[3], C.deBg
    elseif status == "PASS" then
        return "X", C.passTxt[1], C.passTxt[2], C.passTxt[3], { 0.18, 0.036, 0.046, 0.95 }
    end
    return "?", C.waitTxt[1], C.waitTxt[2], C.waitTxt[3], { 0.14, 0.105, 0.028, 0.92 }
end

local function SortMembersForDisplay(entry)
    local list = {}
    local showPassed = not R.db or R.db.showPassedMembers ~= false
    local showOffline = not R.db or R.db.showOffline ~= false
    local srcMembers = entry.members or {}
    if entry.memberOrder then
        for _, key in ipairs(entry.memberOrder) do
            local m = srcMembers[key]
            if m then
                if (showPassed or m.status ~= "PASS") and (showOffline or m.online ~= false) then
                    list[#list + 1] = m
                end
            end
        end
    else
        for _, m in ipairs(srcMembers) do
            if (showPassed or m.status ~= "PASS") and (showOffline or m.online ~= false) then
                list[#list + 1] = m
            end
        end
    end
    if not R.db or R.db.sortByRoll ~= false then
        local prio = { NEED = 4, GREED = 3, DE = 3, PENDING = 1, PASS = 0 }
        table.sort(list, function(a, b)
            if a.isWinner ~= b.isWinner then return a.isWinner == true end
            local pa, pb = prio[a.status] or 1, prio[b.status] or 1
            if pa ~= pb then return pa > pb end
            local ra, rb = a.roll or -1, b.roll or -1
            if ra ~= rb then return ra > rb end
            if a.isPlayer ~= b.isPlayer then return a.isPlayer == true end
            return (a.name or "") < (b.name or "")
        end)
    end
    return list
end

local function ComputeTally(entry)
    local need, greed, de, pass, wait = 0, 0, 0, 0, 0
    local src = entry.members or {}
    local iter = entry.memberOrder
    if iter then
        for _, key in ipairs(iter) do
            local m = src[key]
            if m then
                if m.status == "NEED" then need = need + 1
                elseif m.status == "GREED" then greed = greed + 1
                elseif m.status == "DE" then de = de + 1
                elseif m.status == "PASS" then pass = pass + 1
                else wait = wait + 1 end
            end
        end
    else
        for _, m in ipairs(src) do
            if m.status == "NEED" then need = need + 1
            elseif m.status == "GREED" then greed = greed + 1
            elseif m.status == "DE" then de = de + 1
            elseif m.status == "PASS" then pass = pass + 1
            else wait = wait + 1 end
        end
    end
    return need, greed, de, pass, wait
end

local function RenderMemberRows(well, pool, entry)
    for _, row in ipairs(pool) do row:Hide() end
    if not entry then
        well:UpdateScroll(1)
        return
    end
    local sorted = SortMembersForDisplay(entry)
    local y = 0
    local rowH = 28
    local gap = 4
    local w = max(180, (well.scrollFrame:GetWidth() or 280) - 2)
    for i, m in ipairs(sorted) do
        local row = pool[i]
        if not row then
            row = CreateFrame("Frame", nil, well.content)
            row:SetHeight(rowH)
            row.bg = Solid(row, C.card[1], C.card[2], C.card[3], 0.95)
            row.bg:SetAllPoints()
            row.bdr = Border(row, C.border[1], C.border[2], C.border[3], 0.75)
            row.badge = CreateFrame("Frame", nil, row)
            row.badge:SetSize(20, 20)
            row.badge:SetPoint("LEFT", 6, 0)
            row.badge.bg = Solid(row.badge, C.well[1], C.well[2], C.well[3], 1)
            row.badge.bg:SetAllPoints()
            row.badge.txt = Label(row.badge, 12, 1, 1, 1, "CENTER")
            row.badge.txt:SetPoint("CENTER", 0, 0)
            row.nameTxt = Label(row, 12, C.text[1], C.text[2], C.text[3], "LEFT")
            row.nameTxt:SetPoint("LEFT", row.badge, "RIGHT", 8, 0)
            row.nameTxt:SetPoint("RIGHT", -104, 0)
            row.nameTxt:SetWordWrap(false)
            row.statusTxt = Label(row, 11, C.sub[1], C.sub[2], C.sub[3], "RIGHT")
            row.statusTxt:SetPoint("RIGHT", -8, 0)
            row.statusTxt:SetWidth(94)
            pool[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", well.content, "TOPLEFT", 0, -y)
        row:SetWidth(w)
        local glyph, gr, gg, gb, badgeBg = StatusBadgeStyle(m.status, m.isWinner)
        row.badge.bg:SetVertexColor(badgeBg[1], badgeBg[2], badgeBg[3], badgeBg[4] or 1)
        row.badge.txt:SetText(glyph)
        row.badge.txt:SetTextColor(gr, gg, gb)
        if m.isWinner then
            row.bg:SetVertexColor(C.winBg[1], C.winBg[2], C.winBg[3], 0.92)
            row.bdr:SetColor(C.winBrd[1], C.winBrd[2], C.winBrd[3], 0.95)
        else
            row.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 0.94)
            row.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.70)
        end
        local cr, cg, cb = ClassRGB(m.class)
        local displayName = m.name or "Unknown"
        if m.isPlayer then displayName = displayName .. " (You)" end
        if m.online == false then
            displayName = displayName .. " (Off)"
            row.nameTxt:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        else
            row.nameTxt:SetTextColor(cr, cg, cb)
        end
        row.nameTxt:SetText(displayName)
        row.statusTxt:SetText(FormatStatusLabel(m.status, m.roll, m.isWinner))
        row.statusTxt:SetTextColor(gr, gg, gb)
        row:Show()
        y = y + rowH + gap
    end
    well:UpdateScroll(max(1, y - gap))
end

-- ============================================================================
-- 1. MAIN DUAL-PANE ROLL MANAGER WINDOW
-- ============================================================================
local mainFrame = nil
local itemCardPool = {}
local memberRowPool = {}

local function FindSelectedEntry(visibleList)
    if R.selectedKey then
        for _, e in ipairs(visibleList) do
            if e.key == R.selectedKey then return e end
        end
    end
    local first = visibleList[1]
    R.selectedKey = first and first.key or nil
    return first
end

local function InsertChatLink(link)
    if not R.Text(link) then return false end
    if R.InCombat and R.InCombat() then
        if DEFAULT_CHAT_FRAME and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
            pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, "|cffc8b3efRoll Manager:|r Item linking to chat is unavailable during combat.")
        end
        return false
    end
    if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
        local ok, inserted = pcall(ChatFrameUtil.InsertLink, link)
        return ok and inserted ~= false
    elseif type(ChatEdit_InsertLink) == "function" then
        local ok, inserted = pcall(ChatEdit_InsertLink, link)
        return ok and inserted ~= false
    end
    return false
end
R.InsertChatLink = InsertChatLink

local function CreateItemCard(parent)
    local card = CreateFrame("Button", nil, parent)
    card:SetHeight(112)
    card.bg = Solid(card, C.card[1], C.card[2], C.card[3], 0.97)
    card.bg:SetAllPoints()
    card.bdr = Border(card, C.border[1], C.border[2], C.border[3], 0.90)
    local t = Theme()
    card.leftAccent = Solid(card, t.accent[1], t.accent[2], t.accent[3], 1, "ARTWORK", 2)
    card.leftAccent:SetPoint("TOPLEFT", 0, 0)
    card.leftAccent:SetPoint("BOTTOMLEFT", 0, 0)
    card.leftAccent:SetWidth(3)

    -- Item icon (hover for tooltip, shift-click to link)
    local iconBtn = CreateFrame("Button", nil, card)
    iconBtn:SetSize(36, 36)
    iconBtn:SetPoint("TOPLEFT", 12, -10)
    iconBtn.bdr = Border(iconBtn, 0.6, 0.6, 0.6, 1)
    iconBtn.tex = iconBtn:CreateTexture(nil, "ARTWORK")
    iconBtn.tex:SetPoint("TOPLEFT", 1, -1)
    iconBtn.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    iconBtn.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    iconBtn:SetScript("OnEnter", function(self)
        local e = card._entry
        if not e or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if not e.isTest and e.rollID and not e.resolved and GameTooltip.SetLootRollItem then
            pcall(GameTooltip.SetLootRollItem, GameTooltip, e.rollID)
        elseif e.link and GameTooltip.SetHyperlink then
            pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
        else
            GameTooltip:SetText(e.name or "Item")
        end
        GameTooltip:Show()
    end)
    iconBtn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    iconBtn:SetScript("OnClick", function()
        local e = card._entry
        if e and e.link and IsShiftKeyDown and R.Read(IsShiftKeyDown) == true then
            InsertChatLink(e.link)
        elseif e then
            R.selectedKey = e.key
            R.RefreshMain()
        end
    end)
    card.iconBtn = iconBtn

    card.itemName = Label(card, 13, 1, 1, 1, "LEFT")
    card.itemName:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 10, -1)
    card.itemName:SetPoint("RIGHT", -92, 0)
    card.itemName:SetWordWrap(false)

    card.typeTag = Label(card, 11, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    card.typeTag:SetWordWrap(false)
    card.typeTag:Hide()

    -- BoP badge
    local bop = CreateFrame("Frame", nil, card)
    bop:SetSize(34, 16)
    bop:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 10, -20)
    bop.bg = Solid(bop, C.bopBg[1], C.bopBg[2], C.bopBg[3], 1)
    bop.bg:SetAllPoints()
    bop.bdr = Border(bop, C.bopBrd[1], C.bopBrd[2], C.bopBrd[3], 1)
    bop.txt = Label(bop, 9, C.bopTxt[1], C.bopTxt[2], C.bopTxt[3], "CENTER")
    bop.txt:SetPoint("CENTER")
    bop.txt:SetText("BoP")
    card.bopBadge = bop

    card.subMeta = Label(card, 10, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    card.subMeta:SetPoint("LEFT", bop, "RIGHT", 6, 0)
    card.subMeta:SetPoint("RIGHT", -84, 0)
    card.subMeta:SetWordWrap(false)

    card.timeTxt = Label(card, 11, C.sub[1], C.sub[2], C.sub[3], "RIGHT")
    card.timeTxt:SetPoint("TOPRIGHT", -12, -12)
    card.timeTxt:SetWidth(76)

    -- Timer bar
    local timerBg = Solid(card, C.well[1], C.well[2], C.well[3], 1, "ARTWORK", 1)
    timerBg:SetPoint("TOPLEFT", 12, -52)
    timerBg:SetPoint("TOPRIGHT", -12, -52)
    timerBg:SetHeight(5)
    local timerFill = Solid(card, 0.22, 0.78, 0.44, 1, "ARTWORK", 2)
    timerFill:SetPoint("TOPLEFT", timerBg, "TOPLEFT", 0, 0)
    timerFill:SetPoint("BOTTOMLEFT", timerBg, "BOTTOMLEFT", 0, 0)
    timerFill:SetWidth(1)
    card.timerBg = timerBg
    card.timerFill = timerFill

    -- Generously padded NEED / GREED / DE buttons on left, PASS isolated on far right
    local btnRow = CreateFrame("Frame", nil, card)
    btnRow:SetPoint("BOTTOMLEFT", 12, 10)
    btnRow:SetPoint("BOTTOMRIGHT", -12, 10)
    btnRow:SetHeight(32)
    card.btnRow = btnRow

    local needBtn = RollActionButton(btnRow, 82, 30, "NEED", C.needBg, C.needHov, C.needBrd, C.needTxt, function()
        if card._entry then R.CastRoll(card._entry, R.ROLL_NEED) end
    end)
    needBtn:SetPoint("LEFT", 0, 0)

    local greedBtn = RollActionButton(btnRow, 82, 30, "GREED", C.greedBg, C.greedHov, C.greedBrd, C.greedTxt, function()
        if card._entry then R.CastRoll(card._entry, R.ROLL_GREED) end
    end)
    greedBtn:SetPoint("LEFT", needBtn, "RIGHT", 10, 0)

    local deBtn = RollActionButton(btnRow, 90, 30, "Disenchant", C.deBg, C.deHov, C.deBrd, C.deTxt, function()
        if card._entry then R.CastRoll(card._entry, R.ROLL_DE) end
    end)
    deBtn.txt:SetFont(FONT, 11, "")
    deBtn:SetPoint("LEFT", greedBtn, "RIGHT", 10, 0)

    local passBtn = RollActionButton(btnRow, 76, 30, "PASS", C.passBg, C.passHov, C.passBrd, C.passTxt, function()
        if card._entry then R.CastRoll(card._entry, R.ROLL_PASS) end
    end)
    passBtn:SetPoint("RIGHT", 0, 0)

    card.needBtn, card.greedBtn, card.passBtn, card.deBtn = needBtn, greedBtn, passBtn, deBtn

    -- Locked vote / winner banner (replaces action buttons once voted or resolved)
    local banner = CreateFrame("Frame", nil, card)
    banner:SetPoint("BOTTOMLEFT", 12, 10)
    banner:SetPoint("BOTTOMRIGHT", -12, 10)
    banner:SetHeight(30)
    banner.bg = Solid(banner, C.well[1], C.well[2], C.well[3], 0.96)
    banner.bg:SetAllPoints()
    banner.bdr = Border(banner, C.border[1], C.border[2], C.border[3], 0.9)
    banner.txt = Label(banner, 11, C.text[1], C.text[2], C.text[3], "CENTER")
    banner.txt:SetPoint("CENTER")
    banner:Hide()
    card.banner = banner

    card:SetScript("OnClick", function(self)
        if self._entry then
            R.selectedKey = self._entry.key
            R.RefreshMain()
        end
    end)
    card:SetScript("OnEnter", function(self)
        if not self._selected then
            self.bg:SetVertexColor(C.cardHov[1], C.cardHov[2], C.cardHov[3], 1)
        end
    end)
    card:SetScript("OnLeave", function(self)
        if self._selected then
            self.bg:SetVertexColor(C.cardSel[1], C.cardSel[2], C.cardSel[3], 1)
        else
            self.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 0.97)
        end
    end)
    return card
end

local function UpdateCardTimer(card, entry, now)
    local showBar = not R.db or R.db.showTimerBar ~= false
    if entry.resolved then
        card.timerBg:Hide()
        card.timerFill:Hide()
        card.timeTxt:SetText(entry.allPassed and "PASSED" or "DONE")
        card.timeTxt:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        return
    end
    local rem = max(0, (entry.expiresAt or now) - now)
    local dur = max(1, entry.duration or 60)
    local frac = max(0, min(1, rem / dur))
    card.timeTxt:SetText(string.format("%ds", floor(rem + 0.5)))
    if rem <= 10 then
        card.timeTxt:SetTextColor(1, 0.36, 0.36)
    else
        card.timeTxt:SetTextColor(C.sub[1], C.sub[2], C.sub[3])
    end
    if showBar then
        card.timerBg:Show()
        card.timerFill:Show()
        local fullW = max(10, (card:GetWidth() or 420) - 24)
        card.timerFill:SetWidth(max(1, floor(fullW * frac)))
        if frac > 0.35 then
            card.timerFill:SetVertexColor(0.20, 0.78, 0.44, 1)
        elseif frac > 0.15 then
            card.timerFill:SetVertexColor(0.95, 0.74, 0.18, 1)
        else
            card.timerFill:SetVertexColor(0.92, 0.25, 0.28, 1)
        end
    else
        card.timerBg:Hide()
        card.timerFill:Hide()
    end
end

local function EnsureMainWindow()
    if mainFrame then return mainFrame end
    -- Portrait 9:16 Flight Deck layout (452 x 764): Active Rolls on top, 5-player Party Status below
    local f = CreateShellWindow("ArchmageXRollManager", 452, 764, "ROLL MANAGER", "v" .. R.version)
    R.mainFrame = f
    mainFrame = f

    -- Header status pill on right next to close button
    local statusPill = CreateFrame("Frame", nil, f.header)
    statusPill:SetSize(134, 22)
    statusPill:SetPoint("RIGHT", f.closeBtn, "LEFT", -8, 0)
    statusPill.bg = Solid(statusPill, C.well[1], C.well[2], C.well[3], 1)
    statusPill.bg:SetAllPoints()
    statusPill.bdr = Border(statusPill, C.border[1], C.border[2], C.border[3], 0.9)
    statusPill.txt = Label(statusPill, 10, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    statusPill.txt:SetPoint("CENTER")
    f.statusPill = statusPill

    -- Sub-toolbar for clear full-word actions
    local toolbar = CreateFrame("Frame", nil, f)
    toolbar:SetPoint("TOPLEFT", 12, -52)
    toolbar:SetPoint("TOPRIGHT", -12, -52)
    toolbar:SetHeight(28)
    local histBtn = FlatButton(toolbar, 86, 24, "History", function() R.OpenHistory() end)
    histBtn:SetPoint("LEFT", 0, 0)
    local clearBtn = FlatButton(toolbar, 118, 24, "Clear Completed", function() R.ClearCompletedRolls() end)
    clearBtn:SetPoint("LEFT", histBtn, "RIGHT", 8, 0)
    local settingsBtn = FlatButton(toolbar, 86, 24, "Settings", function() R.OpenSettings() end)
    settingsBtn:SetPoint("RIGHT", 0, 0)
    f.histBtn, f.clearBtn, f.settingsBtn = histBtn, clearBtn, settingsBtn

    -- Upper Pane: Active Rolls (368px tall, scrollable downward; leaves room for all 5 party rows below)
    local leftPane = CreateFrame("Frame", nil, f)
    leftPane:SetPoint("TOPLEFT", 12, -88)
    leftPane:SetPoint("TOPRIGHT", -12, -88)
    leftPane:SetHeight(368)
    local leftHdr = Label(leftPane, 11, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    leftHdr:SetPoint("TOPLEFT", 2, 0)
    leftHdr:SetText("ACTIVE LOOT ROLLS")
    local leftCount = Label(leftPane, 11, C.muted[1], C.muted[2], C.muted[3], "RIGHT")
    leftCount:SetPoint("TOPRIGHT", -2, 0)
    f.leftCount = leftCount

    local leftWell = CreateScrollWell(leftPane)
    leftWell:SetPoint("TOPLEFT", 0, -16)
    leftWell:SetPoint("BOTTOMRIGHT", 0, 0)
    f.leftWell = leftWell

    local emptyLeft = Label(leftWell, 12, C.muted[1], C.muted[2], C.muted[3], "CENTER")
    emptyLeft:SetPoint("CENTER", 0, 6)
    emptyLeft:SetWidth(340)
    emptyLeft:SetText("No active loot rolls in this session.\nRolls pop up automatically in party/raid, or click Test to preview.")
    f.emptyLeft = emptyLeft

    -- Lower Pane: Party Roll Status (Ready-Check Style)
    local rightPane = CreateFrame("Frame", nil, f)
    rightPane:SetPoint("TOPLEFT", leftPane, "BOTTOMLEFT", 0, -10)
    rightPane:SetPoint("BOTTOMRIGHT", -12, 30)

    local rightHdr = Label(rightPane, 11, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    rightHdr:SetPoint("TOPLEFT", 2, 0)
    rightHdr:SetText("PARTY ROLL STATUS")
    local rightCount = Label(rightPane, 11, C.muted[1], C.muted[2], C.muted[3], "RIGHT")
    rightCount:SetPoint("TOPRIGHT", -2, 0)
    f.rightCount = rightCount

    -- Selected item summary card (compact 44px)
    local selCard = CreateFrame("Frame", nil, rightPane)
    selCard:SetPoint("TOPLEFT", 0, -16)
    selCard:SetPoint("TOPRIGHT", 0, -16)
    selCard:SetHeight(44)
    selCard.bg = Solid(selCard, C.panel[1], C.panel[2], C.panel[3], 1)
    selCard.bg:SetAllPoints()
    selCard.bdr = Border(selCard, C.border[1], C.border[2], C.border[3], 0.95)
    selCard.iconBox = CreateFrame("Frame", nil, selCard)
    selCard.iconBox:SetSize(28, 28)
    selCard.iconBox:SetPoint("LEFT", 8, 0)
    selCard.iconBox.bdr = Border(selCard.iconBox, C.border[1], C.border[2], C.border[3], 1)
    selCard.iconTex = selCard.iconBox:CreateTexture(nil, "ARTWORK")
    selCard.iconTex:SetPoint("TOPLEFT", 1, -1)
    selCard.iconTex:SetPoint("BOTTOMRIGHT", -1, 1)
    selCard.iconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    selCard.title = Label(selCard, 12, C.text[1], C.text[2], C.text[3], "LEFT")
    selCard.title:SetPoint("TOPLEFT", selCard.iconBox, "TOPRIGHT", 8, -1)
    selCard.title:SetPoint("RIGHT", -8, 0)
    selCard.title:SetWordWrap(false)
    selCard.meta = Label(selCard, 10, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    selCard.meta:SetPoint("TOPLEFT", selCard.title, "BOTTOMLEFT", 0, -2)
    selCard.meta:SetPoint("RIGHT", -8, 0)
    selCard.meta:SetWordWrap(false)
    f.selCard = selCard

    -- Tally strip
    local tallyBar = CreateFrame("Frame", nil, rightPane)
    tallyBar:SetPoint("TOPLEFT", selCard, "BOTTOMLEFT", 0, -4)
    tallyBar:SetPoint("TOPRIGHT", selCard, "BOTTOMRIGHT", 0, -4)
    tallyBar:SetHeight(22)
    tallyBar.bg = Solid(tallyBar, C.well[1], C.well[2], C.well[3], 1)
    tallyBar.bg:SetAllPoints()
    tallyBar.bdr = Border(tallyBar, C.border[1], C.border[2], C.border[3], 0.85)
    tallyBar.txt = Label(tallyBar, 10, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    tallyBar.txt:SetPoint("CENTER")
    f.tallyBar = tallyBar

    local rightWell = CreateScrollWell(rightPane)
    rightWell:SetPoint("TOPLEFT", tallyBar, "BOTTOMLEFT", 0, -4)
    rightWell:SetPoint("BOTTOMRIGHT", 0, 0)
    f.rightWell = rightWell

    local emptyRight = Label(rightWell, 11, C.muted[1], C.muted[2], C.muted[3], "CENTER")
    emptyRight:SetPoint("CENTER")
    emptyRight:SetWidth(280)
    emptyRight:SetText("Select a roll above to inspect party member responses.")
    f.emptyRight = emptyRight

    -- Footer bar
    local foot = CreateFrame("Frame", nil, f)
    foot:SetPoint("BOTTOMLEFT", 12, 4)
    foot:SetPoint("BOTTOMRIGHT", -12, 4)
    foot:SetHeight(22)
    local footHint = Label(foot, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    footHint:SetPoint("LEFT", 2, 0)
    footHint:SetText("Resets on new group · Full history saved in History")
    local cmdBadge = CreateFrame("Frame", nil, foot)
    cmdBadge:SetSize(44, 18)
    cmdBadge:SetPoint("RIGHT", -18, 0)
    cmdBadge.bg = Solid(cmdBadge, C.panel[1], C.panel[2], C.panel[3], 1)
    cmdBadge.bg:SetAllPoints()
    cmdBadge.bdr = Border(cmdBadge, C.border[1], C.border[2], C.border[3], 0.9)
    cmdBadge.txt = Label(cmdBadge, 10, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    cmdBadge.txt:SetPoint("CENTER")
    cmdBadge.txt:SetText("/rm")

    -- AngryMobs-matching 6-dot diagonal corner resize grip (linked live with Window Scale)
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
    if grip.SetFrameLevel and f.GetFrameLevel then
        pcall(grip.SetFrameLevel, grip, (f:GetFrameLevel() or 1) + 7)
    end
    local gripDots = {}
    for col = 0, 2 do
        for rowIdx = 0, col do
            local dot = Solid(grip, C.muted[1], C.muted[2], C.muted[3], 1, "OVERLAY", 2)
            dot:SetSize(2, 2)
            dot:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2 - (2 - col) * 3, 2 + rowIdx * 3)
            gripDots[#gripDots + 1] = dot
        end
    end
    grip.dots = gripDots
    grip._hovered = false
    function grip:Paint()
        local t = Theme()
        local cr, cg, cb = self._hovered and t.accentHi[1] or C.muted[1],
                           self._hovered and t.accentHi[2] or C.muted[2],
                           self._hovered and t.accentHi[3] or C.muted[3]
        for _, d in ipairs(self.dots) do d:SetVertexColor(cr, cg, cb, 1) end
    end
    grip:SetScript("OnEnter", function(self) self._hovered = true; self:Paint() end)
    grip:SetScript("OnLeave", function(self) self._hovered = false; self:Paint() end)

    local function CursorUI()
        local ok, cx, cy = pcall(GetCursorPosition)
        local eff = UIParent and UIParent.GetEffectiveScale and R.Read(UIParent.GetEffectiveScale, UIParent) or 1
        if ok and R.Number(cx) and R.Number(cy) and R.Number(eff) and eff > 0 then
            return cx / eff, cy / eff
        end
    end
    local function UpdateMainResize()
        local drag = f._resizing
        if not drag then return end
        local cx, cy = CursorUI()
        if not cx then return end
        local w, h = drag.w, drag.h
        local change = ((cx - drag.cx) * w + (drag.cy - cy) * h) / (w * w + h * h)
        local s = max(0.50, min(drag.limit, floor((drag.scale + change) * 100 + 0.5) / 100))
        if R.db and s ~= R.db.fullScale then
            R.db.fullScale = s
            R.db.point = "TOPLEFT"
            R.db.x = floor((drag.uiLeft / s) + 0.5)
            R.db.y = floor((drag.uiTop / s) + 0.5)
            R.ApplyWindowScale()
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", R.db.x, R.db.y)
            R.RefreshSettings()
        end
    end
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function(self)
        if (R.db and R.db.locked) or f._resizing then return end
        local cx, cy = CursorUI()
        local left = f.GetLeft and R.Read(f.GetLeft, f)
        local top = f.GetTop and R.Read(f.GetTop, f)
        local rootW = UIParent and UIParent.GetWidth and R.Read(UIParent.GetWidth, UIParent) or 1920
        local rootH = UIParent and UIParent.GetHeight and R.Read(UIParent.GetHeight, UIParent) or 1080
        if not cx or not R.Number(left) or not R.Number(top) then return end
        local scale = (R.db and R.db.fullScale) or (f.GetScale and R.Read(f.GetScale, f)) or 1
        local w, h = f:GetWidth() or 452, f:GetHeight() or 764
        local uiLeft = left * scale
        local uiTop = top * scale - rootH
        local fit = min(1.50, max(0.50, (rootW - uiLeft) / w), max(0.50, (rootH + uiTop) / h))
        f._resizing = { cx = cx, cy = cy, w = w, h = h, scale = scale, uiLeft = uiLeft, uiTop = uiTop, limit = max(scale, fit) }
        self:SetScript("OnUpdate", UpdateMainResize)
    end)
    grip:SetScript("OnDragStop", function(self)
        UpdateMainResize()
        f._resizing = nil
        self:SetScript("OnUpdate", nil)
    end)
    grip:SetScript("OnHide", function(self)
        f._resizing = nil
        self:SetScript("OnUpdate", nil)
    end)
    f:SetScript("OnHide", function(self)
        self._resizing = nil
        if self.resizeGrip then self.resizeGrip:SetScript("OnUpdate", nil) end
    end)
    f.resizeGrip = grip

    -- Restore saved position & scale
    if R.db and R.db.point then
        f:ClearAllPoints()
        f:SetPoint(R.db.point, UIParent, R.db.point, R.db.x or 0, R.db.y or 0)
    end

    -- Periodic timer bar refresh while shown
    local elapsedAcc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        elapsedAcc = elapsedAcc + (elapsed or 0)
        if elapsedAcc < 0.1 then return end
        elapsedAcc = 0
        local now = R.Now()
        for _, card in ipairs(itemCardPool) do
            if card:IsShown() and card._entry and not card._entry.resolved then
                UpdateCardTimer(card, card._entry, now)
            end
        end
    end)
    return f
end

local function MeasureFontWidth(fs, fallbackText)
    if fs and fs.SetWidth then fs:SetWidth(0) end
    local w = fs and fs.GetStringWidth and R.Read(fs.GetStringWidth, fs)
    if R.Number(w) and w > 0 then
        return floor(w + 4)
    end
    local txt = fallbackText or (fs and fs.GetText and R.Read(fs.GetText, fs)) or ""
    return max(20, floor(#tostring(txt) * 6.5 + 4))
end

local function ApplyTitleAndTypeTag(itemName, typeTag, availW, typeLabel, tagFontSize, rightBadge, badgeReserveW)
    typeTag:ClearAllPoints()
    if type(typeLabel) == "string" and typeLabel ~= "" then
        local bracketText = "[" .. typeLabel .. "]"
        typeTag:SetFont(FONT, tagFontSize or 11, "")
        typeTag:SetTextColor(C.sub[1], C.sub[2], C.sub[3])
        typeTag:SetText(bracketText)
        local tagW = MeasureFontWidth(typeTag, bracketText)
        local reserve = tagW + 6 + (badgeReserveW or 0)
        local maxNameW = max(70, availW - reserve)
        local rawNameW = MeasureFontWidth(itemName)
        itemName:SetWidth(min(maxNameW, rawNameW))
        typeTag:SetPoint("LEFT", rightBadge or itemName, "RIGHT", 6, 0)
        typeTag:SetWidth(tagW)
        typeTag:Show()
    else
        typeTag:SetText("")
        typeTag:Hide()
        local maxNameW = max(70, availW - (badgeReserveW or 0))
        if rightBadge then
            local rawNameW = MeasureFontWidth(itemName)
            itemName:SetWidth(min(maxNameW, rawNameW))
        else
            itemName:SetWidth(maxNameW)
        end
    end
end

local function ApplyCardLayout(card, compact, hasBoP, typeLabel)
    card.iconBtn:ClearAllPoints()
    card.itemName:ClearAllPoints()
    card.typeTag:ClearAllPoints()
    card.bopBadge:ClearAllPoints()
    card.subMeta:ClearAllPoints()
    card.timeTxt:ClearAllPoints()
    card.timerBg:ClearAllPoints()
    card.btnRow:ClearAllPoints()
    card.banner:ClearAllPoints()

    local cardW = card:GetWidth() or 408
    if compact then
        card.iconBtn:SetSize(24, 24)
        card.iconBtn:SetPoint("TOPLEFT", 10, -6)
        card.timeTxt:SetWidth(42)
        card.timeTxt:SetPoint("TOPRIGHT", -10, -11)
        card.itemName:SetPoint("LEFT", card.iconBtn, "RIGHT", 8, 0)
        local availW = max(80, cardW - 96)
        if hasBoP then
            card.bopBadge:SetSize(28, 14)
            card.bopBadge:SetPoint("LEFT", card.itemName, "RIGHT", 6, 0)
            card.bopBadge:Show()
            ApplyTitleAndTypeTag(card.itemName, card.typeTag, availW, typeLabel, 10, card.bopBadge, 34)
        else
            card.bopBadge:Hide()
            ApplyTitleAndTypeTag(card.itemName, card.typeTag, availW, typeLabel, 10, nil, 0)
        end
        card.subMeta:Hide()
        card.timerBg:SetPoint("TOPLEFT", 10, -34)
        card.timerBg:SetPoint("TOPRIGHT", -10, -34)
        card.timerBg:SetHeight(3)
        card.btnRow:SetPoint("BOTTOMLEFT", 10, 6)
        card.btnRow:SetPoint("BOTTOMRIGHT", -10, 6)
        card.btnRow:SetHeight(24)
        card.banner:SetPoint("BOTTOMLEFT", 10, 6)
        card.banner:SetPoint("BOTTOMRIGHT", -10, 6)
        card.banner:SetHeight(24)
        card.needBtn:SetSize(82, 24)
        card.greedBtn:SetSize(82, 24)
        card.deBtn:SetSize(90, 24)
        card.passBtn:SetSize(76, 24)
    else
        card.iconBtn:SetSize(36, 36)
        card.iconBtn:SetPoint("TOPLEFT", 12, -10)
        card.itemName:SetPoint("TOPLEFT", card.iconBtn, "TOPRIGHT", 10, -1)
        card.timeTxt:SetWidth(76)
        card.timeTxt:SetPoint("TOPRIGHT", -12, -12)
        local availW = max(100, cardW - 152)
        ApplyTitleAndTypeTag(card.itemName, card.typeTag, availW, typeLabel, 11, nil, 0)
        card.subMeta:Show()
        if hasBoP then
            card.bopBadge:SetSize(34, 16)
            card.bopBadge:SetPoint("TOPLEFT", card.iconBtn, "TOPRIGHT", 10, -20)
            card.bopBadge:Show()
            card.subMeta:SetPoint("LEFT", card.bopBadge, "RIGHT", 6, 0)
            card.subMeta:SetPoint("RIGHT", -84, 0)
        else
            card.bopBadge:Hide()
            card.subMeta:SetPoint("TOPLEFT", card.iconBtn, "TOPRIGHT", 10, -22)
            card.subMeta:SetPoint("RIGHT", -84, 0)
        end
        card.timerBg:SetPoint("TOPLEFT", 12, -52)
        card.timerBg:SetPoint("TOPRIGHT", -12, -52)
        card.timerBg:SetHeight(5)
        card.btnRow:SetPoint("BOTTOMLEFT", 12, 10)
        card.btnRow:SetPoint("BOTTOMRIGHT", -12, 10)
        card.btnRow:SetHeight(32)
        card.banner:SetPoint("BOTTOMLEFT", 12, 10)
        card.banner:SetPoint("BOTTOMRIGHT", -12, 10)
        card.banner:SetHeight(30)
        card.needBtn:SetSize(82, 30)
        card.greedBtn:SetSize(82, 30)
        card.deBtn:SetSize(90, 30)
        card.passBtn:SetSize(76, 30)
    end
end

function R.RefreshMain()
    if mainFrame and mainFrame.resizeGrip then
        if R.db and R.db.locked then mainFrame.resizeGrip:Hide() else mainFrame.resizeGrip:Show() end
    end
    if not mainFrame or not mainFrame:IsShown() then return end
    local db = R.db or R.DEFAULTS
    local kind, count = R.GetGroupState()
    local activeCount = 0
    local visible = {}
    for i = #R.currentRolls, 1, -1 do
        local e = R.currentRolls[i]
        if not e.resolved then activeCount = activeCount + 1 end
        if not (db.hideCompleted and e.resolved) then
            visible[#visible + 1] = e
        end
    end
    mainFrame.statusPill.txt:SetText(string.format("%s (%d) · %d active", kind, count, activeCount))
    mainFrame.leftCount:SetText(string.format("%d item%s", #visible, #visible == 1 and "" or "s"))

    local sel = FindSelectedEntry(visible)
    for _, card in ipairs(itemCardPool) do card:Hide() end

    if #visible == 0 then
        mainFrame.emptyLeft:Show()
        mainFrame.leftWell:UpdateScroll(1)
    else
        mainFrame.emptyLeft:Hide()
        local y = 0
        local compact = db.compactRows == true
        local cardH = compact and 74 or 110
        local gap = compact and 5 or 8
        local cardW = max(360, (mainFrame.leftWell.scrollFrame:GetWidth() or 408) - 2)
        local now = R.Now()
        local t = Theme()

        for i, entry in ipairs(visible) do
            local card = itemCardPool[i]
            if not card then
                card = CreateItemCard(mainFrame.leftWell.content)
                itemCardPool[i] = card
            end
            card._entry = entry
            card._selected = (sel and entry.key == sel.key)
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", mainFrame.leftWell.content, "TOPLEFT", 0, -y)
            card:SetSize(cardW, cardH)

            local qr, qg, qb = QualityRGB(entry.quality)
            card.iconBtn.tex:SetTexture(entry.texture or 134400)
            card.iconBtn.bdr:SetColor(qr, qg, qb, 1)
            local title = entry.name or "Unknown Item"
            if (entry.count or 1) > 1 then title = title .. " x" .. entry.count end
            card.itemName:SetText(title)
            card.itemName:SetTextColor(qr, qg, qb)

            local hasBoP = entry.bop and db.showBoPBadge ~= false
            local typeLabel = R.GetItemTypeTag and R.GetItemTypeTag(entry) or nil
            ApplyCardLayout(card, compact, hasBoP, typeLabel)

            local needN, greedN, deN, passN, waitN = ComputeTally(entry)
            local metaStr = entry.isTest and "[TEST] " or ""
            metaStr = metaStr .. string.format("Need %d · Greed %d · Wait %d", needN, greedN, waitN)
            card.subMeta:SetText(metaStr)

            if card._selected then
                card.bg:SetVertexColor(C.cardSel[1], C.cardSel[2], C.cardSel[3], 1)
                card.bdr:SetColor(t.accent[1], t.accent[2], t.accent[3], 1)
                card.leftAccent:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 1)
            else
                card.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 0.97)
                card.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.90)
                card.leftAccent:SetVertexColor(qr, qg, qb, 0.95)
            end

            UpdateCardTimer(card, entry, now)

            if entry.resolved or entry.myVote ~= nil then
                card.btnRow:Hide()
                card.banner:Show()
                if entry.resolved and entry.winner then
                    local winTag = FormatStatusLabel(entry.winType, entry.winRoll, true)
                    card.banner.txt:SetText(string.format("WON BY %s (%s)", entry.winner, winTag))
                    local me = R.StripRealm(R.Read(UnitName, "player") or "")
                    local iWon = (me and entry.winner == me)
                        or (entry.members and entry.members[entry.winner] and entry.members[entry.winner].isPlayer == true)
                    if iWon then
                        card.banner.txt:SetTextColor(1.00, 0.97, 0.80)
                        card.banner.bg:SetVertexColor(C.winBg[1], C.winBg[2], C.winBg[3], 0.95)
                        card.banner.bdr:SetColor(C.winBrd[1], C.winBrd[2], C.winBrd[3], 0.95)
                    else
                        card.banner.txt:SetTextColor(0.72, 0.75, 0.80)
                        card.banner.bg:SetVertexColor(0.055, 0.062, 0.076, 0.96)
                        card.banner.bdr:SetColor(0.22, 0.24, 0.29, 0.90)
                    end
                elseif entry.resolved and entry.allPassed then
                    card.banner.txt:SetText("EVERYONE PASSED")
                    card.banner.txt:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
                    card.banner.bg:SetVertexColor(0.036, 0.041, 0.052, 0.96)
                    card.banner.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.8)
                else
                    local st = entry.myStatus or R.RollTypeToStatus(entry.myVote)
                    local _, gr, gg, gb, bbg = StatusBadgeStyle(st, false)
                    local myTxt
                    if entry.autoGreeded then
                        myTxt = string.format("AUTO-GREEDED (%s) — waiting on party...", entry.autogreedReason or "Rule")
                    elseif entry.autoPassed then
                        myTxt = string.format("AUTO-PASSED (%s) — waiting on party...", entry.autopassReason or "Rule")
                    elseif st == "PASS" then
                        myTxt = "YOU PASSED — waiting on party..."
                    else
                        myTxt = string.format("YOU ROLLED %s — waiting on party...", FormatStatusLabel(st, entry.myRoll, false))
                    end
                    card.banner.txt:SetText(myTxt)
                    card.banner.txt:SetTextColor(gr, gg, gb)
                    card.banner.bg:SetVertexColor(bbg[1], bbg[2], bbg[3], 0.95)
                    card.banner.bdr:SetColor(gr, gg, gb, 0.75)
                end
            else
                card.banner:Hide()
                card.btnRow:Show()
                card.needBtn:SetRollEnabled(entry.canNeed ~= false, entry.reasonNeed or "Cannot roll Need")
                card.greedBtn:SetRollEnabled(entry.canGreed ~= false, entry.reasonGreed or "Cannot roll Greed")
                card.passBtn:SetRollEnabled(true)
                if R.IsDisenchantShown() and entry.canDisenchant then
                    card.deBtn:Show()
                    card.deBtn:SetRollEnabled(true)
                else
                    card.deBtn:Hide()
                end
            end

            card:SetAlpha((entry.resolved and db.fadeCompleted ~= false) and 0.68 or 1.0)
            card:Show()
            y = y + cardH + gap
        end
        mainFrame.leftWell:UpdateScroll(max(1, y - gap))
    end

    -- Right Pane: Selected item + Party Roll Status
    if not sel then
        mainFrame.selCard.iconTex:SetTexture(R.icon)
        mainFrame.selCard.iconBox.bdr:SetColor(C.border[1], C.border[2], C.border[3], 1)
        mainFrame.selCard.title:SetText("No item selected")
        mainFrame.selCard.title:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        mainFrame.selCard.meta:SetText("Waiting for loot roll...")
        mainFrame.rightCount:SetText("")
        mainFrame.tallyBar.txt:SetText("Need 0 · Greed 0 · Pass 0 · Wait 0")
        mainFrame.emptyRight:Show()
        RenderMemberRows(mainFrame.rightWell, memberRowPool, nil)
    else
        mainFrame.emptyRight:Hide()
        local qr, qg, qb = QualityRGB(sel.quality)
        mainFrame.selCard.iconTex:SetTexture(sel.texture or 134400)
        mainFrame.selCard.iconBox.bdr:SetColor(qr, qg, qb, 1)
        mainFrame.selCard.title:SetText(sel.name or "Unknown Item")
        mainFrame.selCard.title:SetTextColor(qr, qg, qb)
        local stateStr = sel.resolved and (sel.winner and ("Winner: " .. sel.winner) or "All Passed") or "Roll In Progress"
        mainFrame.selCard.meta:SetText((sel.bop and "Bind on Pickup · " or "") .. stateStr)

        local needN, greedN, deN, passN, waitN = ComputeTally(sel)
        local totalM = needN + greedN + deN + passN + waitN
        mainFrame.rightCount:SetText(string.format("%d/%d responded", totalM - waitN, totalM))

        if db.showTallyBar ~= false then
            mainFrame.tallyBar:Show()
            local dePart = deN > 0 and string.format(" · |cffcc75ffDE %d|r", deN) or ""
            mainFrame.tallyBar.txt:SetText(string.format(
                "|cff29ff6bNeed %d|r · |cff2edbffGreed %d|r%s · |cffff575cPass %d|r · |cffffc224Wait %d|r",
                needN, greedN, dePart, passN, waitN
            ))
            mainFrame.rightWell:ClearAllPoints()
            mainFrame.rightWell:SetPoint("TOPLEFT", mainFrame.tallyBar, "BOTTOMLEFT", 0, -6)
            mainFrame.rightWell:SetPoint("BOTTOMRIGHT", 0, 0)
        else
            mainFrame.tallyBar:Hide()
            mainFrame.rightWell:ClearAllPoints()
            mainFrame.rightWell:SetPoint("TOPLEFT", mainFrame.selCard, "BOTTOMLEFT", 0, -6)
            mainFrame.rightWell:SetPoint("BOTTOMRIGHT", 0, 0)
        end
        RenderMemberRows(mainFrame.rightWell, memberRowPool, sel)
    end
end

function R.ShowMain()
    if R.db and R.db.closeMiniOnFull and R.miniFrame and R.miniFrame:IsShown() then
        R.miniFrame:Hide()
    end
    local f = EnsureMainWindow()
    R.ApplyWindowScale()
    f:Show()
    R.RefreshMain()
end

function R.HideMain()
    if mainFrame then mainFrame:Hide() end
end

function R.ToggleMain()
    local f = EnsureMainWindow()
    if f:IsShown() then
        f:Hide()
    else
        R.ShowMain()
    end
end

-- ============================================================================
-- 1B. COMPACT NON-STACKING COMBAT MINI ROLLER (SINGLE QUEUED ELEMENT)
-- ============================================================================
local miniFrame = nil
local miniPipPool = {}
R.miniKey = nil

local function FindMiniTarget(pending)
    if #pending == 0 then
        R.miniKey = nil
        return nil, 0
    end
    if R.miniKey then
        for i, e in ipairs(pending) do
            if e.key == R.miniKey then return e, i end
        end
    end
    R.miniKey = pending[1].key
    return pending[1], 1
end

local function UpdateMiniTimer(f, entry, now)
    if not entry or entry.resolved then
        f.timerBg:Hide(); f.timerFill:Hide(); f.timeTxt:SetText("")
        return
    end
    local rem = max(0, (entry.expiresAt or now) - now)
    local dur = max(1, entry.duration or 60)
    local frac = max(0, min(1, rem / dur))
    f.timeTxt:SetText(string.format("%ds", floor(rem + 0.5)))
    if rem <= 10 then
        f.timeTxt:SetTextColor(1, 0.36, 0.36)
    else
        f.timeTxt:SetTextColor(C.sub[1], C.sub[2], C.sub[3])
    end
    if not R.db or R.db.showTimerBar ~= false then
        f.timerBg:Show(); f.timerFill:Show()
        local fullW = max(10, (f:GetWidth() or 348) - 20)
        f.timerFill:SetWidth(max(1, floor(fullW * frac)))
        if frac > 0.35 then
            f.timerFill:SetVertexColor(0.20, 0.78, 0.44, 1)
        elseif frac > 0.15 then
            f.timerFill:SetVertexColor(0.95, 0.74, 0.18, 1)
        else
            f.timerFill:SetVertexColor(0.92, 0.25, 0.28, 1)
        end
    else
        f.timerBg:Hide(); f.timerFill:Hide()
    end
end

local function EnsureMiniWindow()
    if miniFrame then return miniFrame end
    local f = CreateFrame("Frame", "ArchmageXRollManagerMini", UIParent)
    f:SetSize(348, 108)
    f:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(f) elseif f.SetToplevel then f:SetToplevel(true) end
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if R.db and R.db.miniLocked then return end
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if R.db then
            local pt, _, _, x, y = self:GetPoint()
            if pt then
                R.db.miniPoint = pt
                R.db.miniX = floor((x or 0) + 0.5)
                R.db.miniY = floor((y or 0) + 0.5)
            end
        end
    end)
    f:Hide()
    R.miniFrame = f
    miniFrame = f

    f.bg = Solid(f, C.bg[1], C.bg[2], C.bg[3], 1.00)
    f.bg:SetAllPoints()
    f.bdr = Border(f, C.border[1], C.border[2], C.border[3], 1)

    local t = Theme()
    f.topRail = Solid(f, t.accent[1], t.accent[2], t.accent[3], 1, "OVERLAY", 2)
    f.topRail:SetPoint("TOPLEFT", 0, 0)
    f.topRail:SetPoint("TOPRIGHT", 0, 0)
    f.topRail:SetHeight(2)

    -- Compact 24px Queue Header Strip
    local hdr = CreateFrame("Frame", nil, f)
    hdr:SetPoint("TOPLEFT", 1, -2)
    hdr:SetPoint("TOPRIGHT", -1, -2)
    hdr:SetHeight(24)
    hdr.bg = Solid(hdr, C.hdr[1], C.hdr[2], C.hdr[3], 1)
    hdr.bg:SetAllPoints()
    hdr.div = Solid(hdr, C.border[1], C.border[2], C.border[3], 0.9, "BORDER", 1)
    hdr.div:SetPoint("BOTTOMLEFT", 0, 0)
    hdr.div:SetPoint("BOTTOMRIGHT", 0, 0)
    hdr.div:SetHeight(1)
    f.hdr = hdr

    local ico = hdr:CreateTexture(nil, "ARTWORK")
    ico:SetSize(16, 16)
    ico:SetPoint("LEFT", 6, 0)
    ico:SetTexture(R.icon)
    ico:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    f.hdrIcon = ico

    -- High-contrast queue badge ("1 ROLL" vs "1 OF 4 (+3 MORE)")
    local qPill = CreateFrame("Frame", nil, hdr)
    qPill:SetSize(128, 18)
    qPill:SetPoint("LEFT", ico, "RIGHT", 6, 0)
    qPill.bg = Solid(qPill, C.well[1], C.well[2], C.well[3], 1)
    qPill.bg:SetAllPoints()
    qPill.bdr = Border(qPill, C.border[1], C.border[2], C.border[3], 0.95)
    qPill.txt = Label(qPill, 10, C.text[1], C.text[2], C.text[3], "CENTER")
    qPill.txt:SetPoint("CENTER")
    f.queuePill = qPill

    local prevBtn = FlatButton(hdr, 18, 18, "<", function()
        local p = R.GetPendingPlayerRolls()
        if #p <= 1 then return end
        local _, idx = FindMiniTarget(p)
        idx = idx - 1; if idx < 1 then idx = #p end
        R.miniKey = p[idx].key
        R.RefreshMini()
    end)
    prevBtn:SetPoint("LEFT", qPill, "RIGHT", 4, 0)

    local nextBtn = FlatButton(hdr, 18, 18, ">", function()
        local p = R.GetPendingPlayerRolls()
        if #p <= 1 then return end
        local _, idx = FindMiniTarget(p)
        idx = idx + 1; if idx > #p then idx = 1 end
        R.miniKey = p[idx].key
        R.RefreshMini()
    end)
    nextBtn:SetPoint("LEFT", prevBtn, "RIGHT", 2, 0)
    f.prevBtn, f.nextBtn = prevBtn, nextBtn

    -- Clickable quality-colored pip strip for multi-roll visibility
    local pipBar = CreateFrame("Frame", nil, hdr)
    pipBar:SetPoint("LEFT", nextBtn, "RIGHT", 6, 0)
    pipBar:SetPoint("RIGHT", -68, 0)
    pipBar:SetHeight(16)
    f.pipBar = pipBar

    local closeBtn = FlatButton(hdr, 20, 18, "X", function() f:Hide() end)
    closeBtn:SetPoint("RIGHT", -5, 0)
    local fullBtn = FlatButton(hdr, 36, 18, "Full", function()
        if R.db and R.db.closeMiniOnFull then f:Hide() end
        R.ShowMain()
    end)
    fullBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    f.fullBtn, f.closeBtn = fullBtn, closeBtn

    -- Body: Item icon + title + BoP + timer
    local iconBtn = CreateFrame("Button", nil, f)
    iconBtn:SetSize(32, 32)
    iconBtn:SetPoint("TOPLEFT", 10, -32)
    iconBtn.bdr = Border(iconBtn, 0.6, 0.6, 0.6, 1)
    iconBtn.tex = iconBtn:CreateTexture(nil, "ARTWORK")
    iconBtn.tex:SetPoint("TOPLEFT", 1, -1)
    iconBtn.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    iconBtn.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    iconBtn:SetScript("OnEnter", function(self)
        local e = f._entry
        if not e or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if not e.isTest and e.rollID and not e.resolved and GameTooltip.SetLootRollItem then
            pcall(GameTooltip.SetLootRollItem, GameTooltip, e.rollID)
        elseif e.link and GameTooltip.SetHyperlink then
            pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
        else
            GameTooltip:SetText(e.name or "Item")
        end
        GameTooltip:Show()
    end)
    iconBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    iconBtn:SetScript("OnClick", function()
        local e = f._entry
        if e and e.link and IsShiftKeyDown and R.Read(IsShiftKeyDown) == true then
            InsertChatLink(e.link)
        end
    end)
    f.iconBtn = iconBtn

    f.itemName = Label(f, 12, 1, 1, 1, "LEFT")
    f.itemName:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 8, -1)
    f.itemName:SetPoint("RIGHT", -50, 0)
    f.itemName:SetWordWrap(false)

    f.typeTag = Label(f, 11, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    f.typeTag:SetWordWrap(false)
    f.typeTag:Hide()

    local bop = CreateFrame("Frame", nil, f)
    bop:SetSize(30, 14)
    bop:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 8, -17)
    bop.bg = Solid(bop, C.bopBg[1], C.bopBg[2], C.bopBg[3], 1)
    bop.bg:SetAllPoints()
    bop.bdr = Border(bop, C.bopBrd[1], C.bopBrd[2], C.bopBrd[3], 1)
    bop.txt = Label(bop, 9, C.bopTxt[1], C.bopTxt[2], C.bopTxt[3], "CENTER")
    bop.txt:SetPoint("CENTER")
    bop.txt:SetText("BoP")
    f.bopBadge = bop

    f.subMeta = Label(f, 10, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    f.subMeta:SetPoint("LEFT", bop, "RIGHT", 6, 0)
    f.subMeta:SetPoint("RIGHT", -46, 0)
    f.subMeta:SetWordWrap(false)

    f.timeTxt = Label(f, 11, C.sub[1], C.sub[2], C.sub[3], "RIGHT")
    f.timeTxt:SetPoint("TOPRIGHT", -10, -34)
    f.timeTxt:SetWidth(38)

    local timerBg = Solid(f, C.well[1], C.well[2], C.well[3], 1, "ARTWORK", 1)
    timerBg:SetPoint("TOPLEFT", 10, -68)
    timerBg:SetPoint("TOPRIGHT", -10, -68)
    timerBg:SetHeight(4)
    local timerFill = Solid(f, 0.22, 0.78, 0.44, 1, "ARTWORK", 2)
    timerFill:SetPoint("TOPLEFT", timerBg, "TOPLEFT", 0, 0)
    timerFill:SetPoint("BOTTOMLEFT", timerBg, "BOTTOMLEFT", 0, 0)
    timerFill:SetWidth(1)
    f.timerBg, f.timerFill = timerBg, timerFill

    -- Action buttons: NEED · GREED · DE ... PASS (exact same order as full window)
    local btnRow = CreateFrame("Frame", nil, f)
    btnRow:SetPoint("BOTTOMLEFT", 10, 8)
    btnRow:SetPoint("BOTTOMRIGHT", -10, 8)
    btnRow:SetHeight(26)
    f.btnRow = btnRow

    local needBtn = RollActionButton(btnRow, 78, 25, "NEED", C.needBg, C.needHov, C.needBrd, C.needTxt, function()
        if f._entry then R.CastRoll(f._entry, R.ROLL_NEED) end
    end)
    needBtn:SetPoint("LEFT", 0, 0)

    local greedBtn = RollActionButton(btnRow, 78, 25, "GREED", C.greedBg, C.greedHov, C.greedBrd, C.greedTxt, function()
        if f._entry then R.CastRoll(f._entry, R.ROLL_GREED) end
    end)
    greedBtn:SetPoint("LEFT", needBtn, "RIGHT", 8, 0)

    local deBtn = RollActionButton(btnRow, 88, 28, "Disenchant", C.deBg, C.deHov, C.deBrd, C.deTxt, function()
        if f._entry then R.CastRoll(f._entry, R.ROLL_DE) end
    end)
    deBtn.txt:SetFont(FONT, 11, "")
    deBtn:SetPoint("LEFT", greedBtn, "RIGHT", 8, 0)

    local passBtn = RollActionButton(btnRow, 68, 25, "PASS", C.passBg, C.passHov, C.passBrd, C.passTxt, function()
        if f._entry then R.CastRoll(f._entry, R.ROLL_PASS) end
    end)
    passBtn:SetPoint("RIGHT", 0, 0)
    f.needBtn, f.greedBtn, f.deBtn, f.passBtn = needBtn, greedBtn, deBtn, passBtn

    local function ApplyMiniLayout(frame, compact)
        frame.hdrIcon:ClearAllPoints()
        frame.queuePill:ClearAllPoints()
        frame.prevBtn:ClearAllPoints()
        frame.nextBtn:ClearAllPoints()
        frame.pipBar:ClearAllPoints()
        frame.closeBtn:ClearAllPoints()
        frame.fullBtn:ClearAllPoints()
        frame.iconBtn:ClearAllPoints()
        frame.itemName:ClearAllPoints()
        frame.bopBadge:ClearAllPoints()
        frame.timeTxt:ClearAllPoints()
        frame.timerBg:ClearAllPoints()
        frame.btnRow:ClearAllPoints()
        frame.needBtn:ClearAllPoints()
        frame.greedBtn:ClearAllPoints()
        frame.deBtn:ClearAllPoints()
        frame.passBtn:ClearAllPoints()

        if compact then
            frame:SetSize(348, 108)
            frame.hdr:SetHeight(24)
            frame.hdrIcon:SetSize(16, 16)
            frame.hdrIcon:SetPoint("LEFT", 6, 0)
            frame.queuePill:SetSize(128, 18)
            frame.queuePill:SetPoint("LEFT", frame.hdrIcon, "RIGHT", 6, 0)
            frame.prevBtn:SetSize(18, 18)
            frame.prevBtn:SetPoint("LEFT", frame.queuePill, "RIGHT", 4, 0)
            frame.nextBtn:SetSize(18, 18)
            frame.nextBtn:SetPoint("LEFT", frame.prevBtn, "RIGHT", 2, 0)
            frame.closeBtn:SetSize(20, 18)
            frame.closeBtn:SetPoint("RIGHT", -5, 0)
            frame.fullBtn:SetSize(36, 18)
            frame.fullBtn:SetPoint("RIGHT", frame.closeBtn, "LEFT", -4, 0)
            frame.pipBar:SetPoint("LEFT", frame.nextBtn, "RIGHT", 6, 0)
            frame.pipBar:SetPoint("RIGHT", frame.fullBtn, "LEFT", -4, 0)
            frame.iconBtn:SetSize(32, 32)
            frame.iconBtn:SetPoint("TOPLEFT", 10, -32)
            frame.itemName:SetFont(FONT, 12, "")
            frame.itemName:SetPoint("TOPLEFT", frame.iconBtn, "TOPRIGHT", 8, -1)
            frame.itemName:SetPoint("RIGHT", -50, 0)
            frame.bopBadge:SetSize(30, 14)
            frame.bopBadge:SetPoint("TOPLEFT", frame.iconBtn, "TOPRIGHT", 8, -17)
            frame.timeTxt:SetPoint("TOPRIGHT", -10, -34)
            frame.timerBg:SetPoint("TOPLEFT", 10, -68)
            frame.timerBg:SetPoint("TOPRIGHT", -10, -68)
            frame.timerBg:SetHeight(4)
            frame.btnRow:SetPoint("BOTTOMLEFT", 10, 8)
            frame.btnRow:SetPoint("BOTTOMRIGHT", -10, 8)
            frame.btnRow:SetHeight(26)
            frame.needBtn:SetSize(70, 25); frame.needBtn:SetPoint("LEFT", 0, 0)
            frame.greedBtn:SetSize(70, 25); frame.greedBtn:SetPoint("LEFT", frame.needBtn, "RIGHT", 7, 0)
            frame.deBtn:SetSize(84, 25); frame.deBtn.txt:SetFont(FONT, 10, ""); frame.deBtn:SetPoint("LEFT", frame.greedBtn, "RIGHT", 7, 0)
            frame.passBtn:SetSize(64, 25); frame.passBtn:SetPoint("RIGHT", 0, 0)
        else
            frame:SetSize(386, 128)
            frame.hdr:SetHeight(26)
            frame.hdrIcon:SetSize(18, 18)
            frame.hdrIcon:SetPoint("LEFT", 8, 0)
            frame.queuePill:SetSize(134, 19)
            frame.queuePill:SetPoint("LEFT", frame.hdrIcon, "RIGHT", 8, 0)
            frame.prevBtn:SetSize(20, 19)
            frame.prevBtn:SetPoint("LEFT", frame.queuePill, "RIGHT", 4, 0)
            frame.nextBtn:SetSize(20, 19)
            frame.nextBtn:SetPoint("LEFT", frame.prevBtn, "RIGHT", 2, 0)
            frame.closeBtn:SetSize(22, 19)
            frame.closeBtn:SetPoint("RIGHT", -6, 0)
            frame.fullBtn:SetSize(40, 19)
            frame.fullBtn:SetPoint("RIGHT", frame.closeBtn, "LEFT", -5, 0)
            frame.pipBar:SetPoint("LEFT", frame.nextBtn, "RIGHT", 6, 0)
            frame.pipBar:SetPoint("RIGHT", frame.fullBtn, "LEFT", -4, 0)
            frame.iconBtn:SetSize(36, 36)
            frame.iconBtn:SetPoint("TOPLEFT", 12, -36)
            frame.itemName:SetFont(FONT, 13, "")
            frame.itemName:SetPoint("TOPLEFT", frame.iconBtn, "TOPRIGHT", 10, -1)
            frame.itemName:SetPoint("RIGHT", -54, 0)
            frame.bopBadge:SetSize(32, 15)
            frame.bopBadge:SetPoint("TOPLEFT", frame.iconBtn, "TOPRIGHT", 10, -20)
            frame.timeTxt:SetPoint("TOPRIGHT", -12, -38)
            frame.timerBg:SetPoint("TOPLEFT", 12, -78)
            frame.timerBg:SetPoint("TOPRIGHT", -12, -78)
            frame.timerBg:SetHeight(5)
            frame.btnRow:SetPoint("BOTTOMLEFT", 12, 10)
            frame.btnRow:SetPoint("BOTTOMRIGHT", -12, 10)
            frame.btnRow:SetHeight(28)
            frame.needBtn:SetSize(76, 28); frame.needBtn:SetPoint("LEFT", 0, 0)
            frame.greedBtn:SetSize(76, 28); frame.greedBtn:SetPoint("LEFT", frame.needBtn, "RIGHT", 8, 0)
            frame.deBtn:SetSize(88, 28); frame.deBtn.txt:SetFont(FONT, 11, ""); frame.deBtn:SetPoint("LEFT", frame.greedBtn, "RIGHT", 8, 0)
            frame.passBtn:SetSize(72, 28); frame.passBtn:SetPoint("RIGHT", 0, 0)
        end
    end
    f.ApplyLayout = ApplyMiniLayout
    ApplyMiniLayout(f, R.db and R.db.compactMini == true)

    -- Position in Blizzard default GroupLootContainer zone
    local pt = (R.db and R.db.miniPoint) or "BOTTOM"
    local mx = (R.db and R.db.miniX) or 0
    local my = (R.db and R.db.miniY) or 230
    f:ClearAllPoints()
    f:SetPoint(pt, UIParent, pt, mx, my)

    local acc = 0
    f:SetScript("OnUpdate", function(self, elapsed)
        acc = acc + (elapsed or 0)
        if acc < 0.1 then return end
        acc = 0
        local now = R.Now()
        if self._entry and not self._entry.resolved and self._entry.expiresAt and now >= self._entry.expiresAt then
            R.ExpireRoll(self._entry, false)
            return
        end
        if self._entry then UpdateMiniTimer(self, self._entry, now) end
    end)
    return f
end

function R.RefreshMini()
    if not miniFrame then return end
    local pending = R.GetPendingPlayerRolls()
    if #pending == 0 then
        miniFrame._entry = nil
        if miniFrame:IsShown() then miniFrame:Hide() end
        return
    end
    if not miniFrame:IsShown() then return end

    local db = R.db or R.DEFAULTS
    if miniFrame.ApplyLayout then
        miniFrame:ApplyLayout(db.compactMini == true)
    end

    local entry, idx = FindMiniTarget(pending)
    miniFrame._entry = entry
    local total = #pending
    if total > 1 then
        miniFrame.queuePill.txt:SetText(string.format("%d OF %d (+%d MORE)", idx, total, total - 1))
        miniFrame.queuePill.bg:SetVertexColor(0.26, 0.17, 0.03, 1)
        miniFrame.queuePill.bdr:SetColor(C.winBrd[1], C.winBrd[2], C.winBrd[3], 1)
        miniFrame.queuePill.txt:SetTextColor(1.00, 0.88, 0.36)
        miniFrame.prevBtn:Show(); miniFrame.nextBtn:Show()
    else
        miniFrame.queuePill.txt:SetText("1 ACTIVE ROLL")
        miniFrame.queuePill.bg:SetVertexColor(C.well[1], C.well[2], C.well[3], 1)
        miniFrame.queuePill.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.95)
        miniFrame.queuePill.txt:SetTextColor(C.sub[1], C.sub[2], C.sub[3])
        miniFrame.prevBtn:Hide(); miniFrame.nextBtn:Hide()
    end

    -- Render quality-colored clickable pips (up to 8 visible pips)
    for _, p in ipairs(miniPipPool) do p:Hide() end
    if total > 1 then
        local showN = min(total, 8)
        for i = 1, showN do
            local pip = miniPipPool[i]
            if not pip then
                pip = CreateFrame("Button", nil, miniFrame.pipBar)
                pip:SetSize(8, 8)
                pip.bg = Solid(pip, 1, 1, 1, 1)
                pip.bg:SetAllPoints()
                pip.bdr = Border(pip, 0, 0, 0, 0.9)
                pip:SetScript("OnClick", function(self)
                    if self._key then R.miniKey = self._key; R.RefreshMini() end
                end)
                miniPipPool[i] = pip
            end
            local pe = pending[i]
            local pr, pg, pb = QualityRGB(pe.quality)
            pip._key = pe.key
            pip:ClearAllPoints()
            pip:SetPoint("LEFT", (i - 1) * 10, 0)
            if i == idx then
                pip:SetSize(10, 10)
                pip.bg:SetVertexColor(pr, pg, pb, 1)
                pip.bdr:SetColor(1, 1, 1, 1)
            else
                pip:SetSize(7, 7)
                pip.bg:SetVertexColor(pr, pg, pb, 0.55)
                pip.bdr:SetColor(0.1, 0.1, 0.1, 0.85)
            end
            pip:Show()
        end
    end

    local qr, qg, qb = QualityRGB(entry.quality)
    miniFrame.iconBtn.tex:SetTexture(entry.texture or 134400)
    miniFrame.iconBtn.bdr:SetColor(qr, qg, qb, 1)
    local title = entry.name or "Unknown Item"
    if (entry.count or 1) > 1 then title = title .. " x" .. entry.count end
    miniFrame.itemName:SetText(title)
    miniFrame.itemName:SetTextColor(qr, qg, qb)

    local isCompactMini = db.compactMini == true
    local miniAvailW = isCompactMini and 244 or 272
    local miniTypeLabel = R.GetItemTypeTag and R.GetItemTypeTag(entry) or nil
    miniFrame.itemName:ClearAllPoints()
    miniFrame.itemName:SetPoint("TOPLEFT", miniFrame.iconBtn, "TOPRIGHT", isCompactMini and 8 or 10, -1)
    ApplyTitleAndTypeTag(miniFrame.itemName, miniFrame.typeTag, miniAvailW, miniTypeLabel, isCompactMini and 10 or 11, nil, 0)

    if entry.bop and db.showBoPBadge ~= false then
        miniFrame.bopBadge:Show()
        miniFrame.subMeta:ClearAllPoints()
        miniFrame.subMeta:SetPoint("LEFT", miniFrame.bopBadge, "RIGHT", 6, 0)
        miniFrame.subMeta:SetPoint("RIGHT", -46, 0)
    else
        miniFrame.bopBadge:Hide()
        miniFrame.subMeta:ClearAllPoints()
        miniFrame.subMeta:SetPoint("TOPLEFT", miniFrame.iconBtn, "TOPRIGHT", 8, -18)
        miniFrame.subMeta:SetPoint("RIGHT", -46, 0)
    end
    local needN, greedN, _, _, waitN = ComputeTally(entry)
    miniFrame.subMeta:SetText(string.format("%sNeed %d · Greed %d · Wait %d", entry.isTest and "[TEST] " or "", needN, greedN, waitN))

    miniFrame.needBtn:SetRollEnabled(entry.canNeed ~= false, entry.reasonNeed or "Cannot roll Need")
    miniFrame.greedBtn:SetRollEnabled(entry.canGreed ~= false, entry.reasonGreed or "Cannot roll Greed")
    miniFrame.passBtn:SetRollEnabled(true)
    if R.IsDisenchantShown() and entry.canDisenchant then
        miniFrame.deBtn:Show()
        miniFrame.deBtn:SetRollEnabled(true)
    else
        miniFrame.deBtn:Hide()
    end
    UpdateMiniTimer(miniFrame, entry, R.Now())
end

function R.ShowMini()
    local pending = R.GetPendingPlayerRolls()
    if #pending == 0 then
        if miniFrame then miniFrame:Hide() end
        return
    end
    local f = EnsureMiniWindow()
    R.ApplyWindowScale()
    f:Show()
    R.RefreshMini()
end

function R.HideMini()
    if miniFrame then miniFrame:Hide() end
end

function R.ToggleMini()
    local f = EnsureMiniWindow()
    if f:IsShown() then
        f:Hide()
    else
        R.ShowMini()
    end
end

-- ============================================================================
-- 2. SEPARATE ROLL HISTORY WINDOW
-- ============================================================================
local histFrame = nil
local histRowPool = {}
local histMemberPool = {}
local histState = { search = "", minQuality = 0, outcome = "ALL", selectedIdx = 1, clearArmed = false }

local function MatchesHistoryFilter(rec)
    if (rec.quality or 1) < histState.minQuality then return false end
    if histState.outcome == "WON_ME" then
        local me = R.StripRealm(R.Read(UnitName, "player") or "")
        if not rec.winner or rec.winner ~= me then return false end
    elseif histState.outcome == "NEED" then
        if rec.winType ~= "NEED" and rec.myStatus ~= "NEED" then return false end
    elseif histState.outcome == "GREED" then
        if rec.winType ~= "GREED" and rec.myStatus ~= "GREED" then return false end
    elseif histState.outcome == "PASS" then
        if not rec.allPassed and rec.myStatus ~= "PASS" then return false end
    end
    if histState.search ~= "" then
        local needle = histState.search:lower()
        local hay = ((rec.name or "") .. " " .. (rec.winner or "") .. " " .. (rec.zone or "")):lower()
        if not hay:find(needle, 1, true) then return false end
    end
    return true
end

local function FormatTimestamp(ts)
    if type(date) == "function" and type(ts) == "number" and ts > 0 then
        return date("%m/%d %H:%M", ts)
    end
    return "--"
end

local clearConfirmFrame = nil

local function EnsureClearConfirmDialog()
    if clearConfirmFrame then return clearConfirmFrame end
    local f = CreateShellWindow("ArchmageXRollManagerClearConfirm", 388, 168, "CLEAR ROLL HISTORY", "CONFIRM")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    R.clearConfirmFrame = f
    clearConfirmFrame = f

    f.msg = Label(f, 12, C.text[1], C.text[2], C.text[3], "CENTER")
    f.msg:SetPoint("TOPLEFT", 18, -62)
    f.msg:SetPoint("TOPRIGHT", -18, -62)

    local cancelBtn = FlatButton(f, 120, 28, "Cancel", function() f:Hide() end)
    cancelBtn:SetPoint("BOTTOMLEFT", 24, 16)

    local confirmBtn = RollActionButton(f, 164, 28, "CLEAR ALL HISTORY", C.passBg, C.passHov, C.passBrd, C.passTxt, function()
        R.ClearHistory()
        f:Hide()
    end)
    confirmBtn:SetPoint("BOTTOMRIGHT", -24, 16)
    f.cancelBtn, f.confirmBtn = cancelBtn, confirmBtn
    return f
end

function R.PromptClearHistory()
    local count = (R.db and R.db.history) and #R.db.history or 0
    if count == 0 then return end
    local f = EnsureClearConfirmDialog()
    f.msg:SetText(string.format("Permanently delete all %d saved roll history entr%s?\nThis cannot be undone.", count, count == 1 and "y" or "ies"))
    R.ApplyWindowScale()
    f:Show()
end

local function EnsureHistoryWindow()
    if histFrame then return histFrame end
    local f = CreateShellWindow("ArchmageXRollManagerHistory", 820, 540, "ROLL HISTORY", "0 saved")
    R.histFrame = f
    histFrame = f

    local clearBtn = FlatButton(f.header, 96, 24, "Clear History", function()
        R.PromptClearHistory()
    end)
    clearBtn:SetPoint("RIGHT", f.closeBtn, "LEFT", -8, 0)
    f.clearBtn = clearBtn

    -- Filter bar
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", 12, -56)
    bar:SetPoint("TOPRIGHT", -12, -56)
    bar:SetHeight(32)

    local searchBox = CreateFrame("EditBox", nil, bar)
    searchBox:SetSize(200, 24)
    searchBox:SetPoint("LEFT", 0, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetFont(FONT, 11, "")
    searchBox:SetTextColor(C.text[1], C.text[2], C.text[3])
    searchBox:SetTextInsets(8, 8, 0, 0)
    searchBox.bg = Solid(searchBox, C.well[1], C.well[2], C.well[3], 1)
    searchBox.bg:SetAllPoints()
    searchBox.bdr = Border(searchBox, C.border[1], C.border[2], C.border[3], 1)
    searchBox.ph = Label(searchBox, 11, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    searchBox.ph:SetPoint("LEFT", 8, 0)
    searchBox.ph:SetText("Search item, winner, zone...")
    searchBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        histState.search = txt
        if txt == "" then self.ph:Show() else self.ph:Hide() end
        R.RefreshHistory()
    end)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f.searchBox = searchBox

    -- Quality filter chips
    f.qualBtns = {}
    local quals = { { 0, "All" }, { 2, "Green+" }, { 3, "Blue+" }, { 4, "Epic+" } }
    local prev = searchBox
    for idx, q in ipairs(quals) do
        local b = FlatButton(bar, 54, 24, q[2], function()
            histState.minQuality = q[1]
            R.RefreshHistory()
        end)
        b:SetPoint("LEFT", prev, "RIGHT", idx == 1 and 12 or 4, 0)
        b._q = q[1]
        f.qualBtns[idx] = b
        prev = b
    end

    -- Outcome filter chips
    f.outBtns = {}
    local outs = { { "ALL", "Any" }, { "WON_ME", "Won" }, { "NEED", "Need" }, { "GREED", "Greed" }, { "PASS", "Pass" } }
    for idx, o in ipairs(outs) do
        local b = FlatButton(bar, 54, 24, o[2], function()
            histState.outcome = o[1]
            R.RefreshHistory()
        end)
        b:SetPoint("LEFT", prev, "RIGHT", idx == 1 and 12 or 4, 0)
        b._o = o[1]
        f.outBtns[idx] = b
        prev = b
    end

    -- Left list of archived rolls
    local leftWell = CreateScrollWell(f)
    leftWell:SetPoint("TOPLEFT", 12, -96)
    leftWell:SetPoint("BOTTOMLEFT", 12, 12)
    leftWell:SetWidth(474)
    f.leftWell = leftWell

    local emptyHist = Label(leftWell, 12, C.muted[1], C.muted[2], C.muted[3], "CENTER")
    emptyHist:SetPoint("CENTER")
    emptyHist:SetWidth(340)
    emptyHist:SetText("No matching rolls in history yet.\nCompleted real loot rolls are archived here automatically.")
    f.emptyHist = emptyHist

    -- Right detail panel for selected historical roll
    local rightPane = CreateFrame("Frame", nil, f)
    rightPane:SetPoint("TOPLEFT", leftWell, "TOPRIGHT", 12, 0)
    rightPane:SetPoint("BOTTOMRIGHT", -12, 12)

    local detCard = CreateFrame("Frame", nil, rightPane)
    detCard:SetPoint("TOPLEFT", 0, 0)
    detCard:SetPoint("TOPRIGHT", 0, 0)
    detCard:SetHeight(64)
    detCard.bg = Solid(detCard, C.panel[1], C.panel[2], C.panel[3], 1)
    detCard.bg:SetAllPoints()
    detCard.bdr = Border(detCard, C.border[1], C.border[2], C.border[3], 0.95)
    detCard.title = Label(detCard, 12, C.text[1], C.text[2], C.text[3], "LEFT")
    detCard.title:SetPoint("TOPLEFT", 10, -10)
    detCard.title:SetPoint("RIGHT", -10, 0)
    detCard.title:SetWordWrap(false)
    detCard.sub1 = Label(detCard, 10, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    detCard.sub1:SetPoint("TOPLEFT", 10, -28)
    detCard.sub1:SetPoint("RIGHT", -10, 0)
    detCard.sub2 = Label(detCard, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    detCard.sub2:SetPoint("TOPLEFT", 10, -44)
    detCard.sub2:SetPoint("RIGHT", -10, 0)
    f.detCard = detCard

    local rightWell = CreateScrollWell(rightPane)
    rightWell:SetPoint("TOPLEFT", detCard, "BOTTOMLEFT", 0, -8)
    rightWell:SetPoint("BOTTOMRIGHT", 0, 0)
    f.rightWell = rightWell
    return f
end

function R.RefreshHistory()
    if not histFrame or not histFrame:IsShown() then return end
    local all = (R.db and R.db.history) or {}
    histFrame.versionPill.txt:SetText(string.format("%d saved", #all))
    for _, b in ipairs(histFrame.qualBtns) do b:SetActive(b._q == histState.minQuality) end
    for _, b in ipairs(histFrame.outBtns) do b:SetActive(b._o == histState.outcome) end

    local filtered = {}
    for _, rec in ipairs(all) do
        if MatchesHistoryFilter(rec) then filtered[#filtered + 1] = rec end
    end
    for _, row in ipairs(histRowPool) do row:Hide() end

    if #filtered == 0 then
        histFrame.emptyHist:Show()
        histFrame.leftWell:UpdateScroll(1)
        histFrame.detCard.title:SetText("No roll selected")
        histFrame.detCard.title:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        histFrame.detCard.sub1:SetText("")
        histFrame.detCard.sub2:SetText("")
        RenderMemberRows(histFrame.rightWell, histMemberPool, nil)
        return
    end
    histFrame.emptyHist:Hide()
    if histState.selectedIdx > #filtered then histState.selectedIdx = 1 end

    local y = 0
    local rowH = 48
    local gap = 6
    local w = max(360, (histFrame.leftWell.scrollFrame:GetWidth() or 450) - 2)
    local t = Theme()

    for i, rec in ipairs(filtered) do
        local row = histRowPool[i]
        if not row then
            row = CreateFrame("Button", nil, histFrame.leftWell.content)
            row:SetHeight(rowH)
            row.bg = Solid(row, C.card[1], C.card[2], C.card[3], 0.96)
            row.bg:SetAllPoints()
            row.bdr = Border(row, C.border[1], C.border[2], C.border[3], 0.85)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(28, 28)
            row.icon:SetPoint("LEFT", 8, 0)
            row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            row.nameTxt = Label(row, 12, 1, 1, 1, "LEFT")
            row.nameTxt:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, -2)
            row.nameTxt:SetPoint("RIGHT", -92, 0)
            row.nameTxt:SetWordWrap(false)
            row.subTxt = Label(row, 10, C.sub[1], C.sub[2], C.sub[3], "LEFT")
            row.subTxt:SetPoint("TOPLEFT", row.nameTxt, "BOTTOMLEFT", 0, -3)
            row.subTxt:SetPoint("RIGHT", -92, 0)
            row.subTxt:SetWordWrap(false)
            row.timeTxt = Label(row, 10, C.muted[1], C.muted[2], C.muted[3], "RIGHT")
            row.timeTxt:SetPoint("TOPRIGHT", -8, -8)
            row.timeTxt:SetWidth(82)
            row:SetScript("OnClick", function(self)
                histState.selectedIdx = self._idx
                R.RefreshHistory()
            end)
            histRowPool[i] = row
        end
        row._idx = i
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", histFrame.leftWell.content, "TOPLEFT", 0, -y)
        row:SetWidth(w)
        local qr, qg, qb = QualityRGB(rec.quality)
        row.icon:SetTexture(rec.texture or 134400)
        row.nameTxt:SetText(rec.name or "Unknown Item")
        row.nameTxt:SetTextColor(qr, qg, qb)
        local winDesc = rec.winner and string.format("Won: %s (%s)", rec.winner, FormatStatusLabel(rec.winType, rec.winRoll, true))
            or (rec.allPassed and "Everyone Passed" or "Unresolved")
        row.subTxt:SetText(winDesc .. " · " .. (rec.zone or "Unknown"))
        row.timeTxt:SetText(FormatTimestamp(rec.timestamp))
        if i == histState.selectedIdx then
            row.bg:SetVertexColor(C.cardSel[1], C.cardSel[2], C.cardSel[3], 1)
            row.bdr:SetColor(t.accent[1], t.accent[2], t.accent[3], 1)
        else
            row.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 0.96)
            row.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.80)
        end
        row:Show()
        y = y + rowH + gap
    end
    histFrame.leftWell:UpdateScroll(y)

    local sel = filtered[histState.selectedIdx]
    if sel then
        local qr, qg, qb = QualityRGB(sel.quality)
        histFrame.detCard.title:SetText(sel.name or "Unknown Item")
        histFrame.detCard.title:SetTextColor(qr, qg, qb)
        histFrame.detCard.sub1:SetText(sel.winner
            and string.format("Winner: %s (%s)", sel.winner, FormatStatusLabel(sel.winType, sel.winRoll, true))
            or "Everyone Passed")
        histFrame.detCard.sub2:SetText(string.format("%s · %s", sel.zone or "Unknown", FormatTimestamp(sel.timestamp)))
        RenderMemberRows(histFrame.rightWell, histMemberPool, sel)
    end
end

function R.OpenHistory()
    local f = EnsureHistoryWindow()
    R.ApplyWindowScale()
    f:Show()
    R.RefreshHistory()
end

-- ============================================================================
-- 3. FLIGHT DECK SETTINGS WINDOW (22 TOGGLES & STEPPERS)
-- ============================================================================
local settingsFrame = nil
local toggleControls = {}
local stepperControls = {}

local function CreateTeslaSwitch(parent, labelText, key, colorRGB, width, tip)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width or 250, 24)
    local track = CreateFrame("Frame", nil, row)
    track:SetSize(36, 16)
    track:SetPoint("LEFT", 0, 0)
    track.bg = Solid(track, 0.047, 0.051, 0.063, 1)
    track.bg:SetAllPoints()
    track.bdr = Border(track, C.border[1], C.border[2], C.border[3], 1)
    local knob = Solid(track, 0.92, 0.94, 0.98, 1, "OVERLAY", 2)
    knob:SetSize(12, 12)
    knob:SetPoint("LEFT", 2, 0)
    local lr = colorRGB and colorRGB[1] or C.text[1]
    local lg = colorRGB and colorRGB[2] or C.text[2]
    local lb = colorRGB and colorRGB[3] or C.text[3]
    local lbl = Label(row, 11, lr, lg, lb, "LEFT")
    lbl:SetPoint("LEFT", track, "RIGHT", 10, 0)
    lbl:SetPoint("RIGHT", 0, 0)
    lbl:SetText(labelText)
    lbl:SetWordWrap(false)
    row.lbl = lbl

    row._key = key
    function row:Refresh()
        local on
        if self._key == "showDisenchant" and R.IsDisenchantShown then
            on = R.IsDisenchantShown() == true
        else
            on = R.db and R.db[self._key] == true
        end
        local t = Theme()
        knob:ClearAllPoints()
        if on then
            track.bg:SetVertexColor(t.accentDim[1], t.accentDim[2], t.accentDim[3], 1)
            track.bdr:SetColor(t.accent[1], t.accent[2], t.accent[3], 1)
            knob:SetPoint("RIGHT", -2, 0)
            knob:SetVertexColor(1, 1, 1, 1)
        else
            track.bg:SetVertexColor(0.047, 0.051, 0.063, 1)
            track.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.95)
            knob:SetPoint("LEFT", 2, 0)
            knob:SetVertexColor(0.55, 0.60, 0.68, 1)
        end
    end
    row:SetScript("OnClick", function(self)
        if not R.db then return end
        if self._key == "showDisenchant" and R.IsDisenchantShown then
            R.SetOption("showDisenchant", not R.IsDisenchantShown())
        else
            R.SetOption(self._key, not (R.db[self._key] == true))
        end
    end)
    if type(tip) == "string" and tip ~= "" then
        row:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(labelText, 1, 1, 1)
            GameTooltip:AddLine(tip, 0.78, 0.82, 0.88, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
    end
    toggleControls[#toggleControls + 1] = row
    return row
end

local function CreateAlloyStepper(parent, labelText, key, step, fmtFn, labelW)
    local lw = labelW or 150
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(lw + 120, 26)
    local lbl = Label(row, 11, C.text[1], C.text[2], C.text[3], "LEFT")
    lbl:SetPoint("LEFT", 0, 0)
    lbl:SetWidth(lw)
    lbl:SetText(labelText)
    local minus = FlatButton(row, 24, 22, "-", function()
        if R.db then R.SetOption(key, (R.db[key] or 0) - step) end
    end)
    minus:SetPoint("LEFT", lbl, "RIGHT", 4, 0)
    local valTxt = Label(row, 11, C.text[1], C.text[2], C.text[3], "CENTER")
    valTxt:SetPoint("LEFT", minus, "RIGHT", 4, 0)
    valTxt:SetWidth(54)
    local plus = FlatButton(row, 24, 22, "+", function()
        if R.db then R.SetOption(key, (R.db[key] or 0) + step) end
    end)
    plus:SetPoint("LEFT", valTxt, "RIGHT", 4, 0)
    function row:Refresh()
        local v = R.db and R.db[key] or R.DEFAULTS[key]
        valTxt:SetText(fmtFn and fmtFn(v) or tostring(v))
    end
    stepperControls[#stepperControls + 1] = row
    return row
end

local function CreateSectionCard(parent, title, h)
    local card = CreateFrame("Frame", nil, parent)
    card:SetHeight(h)
    card.bg = Solid(card, C.panel[1], C.panel[2], C.panel[3], 0.96)
    card.bg:SetAllPoints()
    card.bdr = Border(card, C.border[1], C.border[2], C.border[3], 0.9)
    local t = Theme()
    card.bar = Solid(card, t.accent[1], t.accent[2], t.accent[3], 1, "OVERLAY", 2)
    card.bar:SetPoint("TOPLEFT", 10, -10)
    card.bar:SetSize(3, 12)
    card.hdr = Label(card, 11, t.accentHi[1], t.accentHi[2], t.accentHi[3], "LEFT")
    card.hdr:SetPoint("LEFT", card.bar, "RIGHT", 7, 0)
    card.hdr:SetText(title)
    return card
end

local function CreateScaleTile(parent, titleText, key)
    local tile = CreateFrame("Frame", nil, parent)
    tile:SetSize(190, 48)
    tile.bg = Solid(tile, C.well[1], C.well[2], C.well[3], 0.96)
    tile.bg:SetAllPoints()
    tile.bdr = Border(tile, C.border[1], C.border[2], C.border[3], 0.85)

    local hdr = Label(tile, 10, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    hdr:SetPoint("TOP", 0, -6)
    hdr:SetText(titleText)

    local valTxt = Label(tile, 11, C.text[1], C.text[2], C.text[3], "CENTER")
    valTxt:SetPoint("BOTTOM", 0, 8)
    valTxt:SetWidth(54)

    local minus = FlatButton(tile, 26, 22, "-", function()
        if R.db then R.SetOption(key, (R.db[key] or 1) - 0.05) end
    end)
    minus:SetPoint("RIGHT", valTxt, "LEFT", -4, 0)

    local plus = FlatButton(tile, 26, 22, "+", function()
        if R.db then R.SetOption(key, (R.db[key] or 1) + 0.05) end
    end)
    plus:SetPoint("LEFT", valTxt, "RIGHT", 4, 0)

    function tile:Refresh()
        local v = R.db and R.db[key] or R.DEFAULTS[key] or 1
        valTxt:SetText(floor(v * 100 + 0.5) .. "%")
    end
    stepperControls[#stepperControls + 1] = tile
    return tile
end

local function EnsureSettingsWindow()
    if settingsFrame then return settingsFrame end
    local f = CreateShellWindow("ArchmageXRollManagerSettings", 640, 774, "ROLL MANAGER SETTINGS", "v" .. R.version)
    R.settingsFrame = f
    settingsFrame = f
    f.sectionCards = {}
    f.toggles = {}

    local autopassBtn = FlatButton(f.header, 108, 24, "Autopass...", function() R.OpenAutopass() end)
    autopassBtn:SetPoint("RIGHT", f.closeBtn, "LEFT", -8, 0)
    f.autopassBtn = autopassBtn

    local autogreedBtn = FlatButton(f.header, 112, 24, "AutoGreed...", function() R.OpenAutogreed() end)
    autogreedBtn:SetPoint("RIGHT", autopassBtn, "LEFT", -8, 0)
    f.autogreedBtn = autogreedBtn

    local function placePair(card, items, startY)
        for idx, spec in ipairs(items) do
            local col = (idx - 1) % 2
            local r = floor((idx - 1) / 2)
            local ctrl = spec.step
                and CreateAlloyStepper(card, spec.label, spec.key, spec.step, spec.fmt)
                or CreateTeslaSwitch(card, spec.label, spec.key, nil, 280, spec.tip)
            ctrl:SetPoint("TOPLEFT", 14 + col * 296, -(startY + r * 30))
            if not spec.step then f.toggles[spec.key] = ctrl end
        end
    end

    -- Section 1: Popup & Automation (9 items = 5 rows -> 188px)
    local c1 = CreateSectionCard(f, "POPUP & AUTOMATION", 188)
    c1:SetPoint("TOPLEFT", 14, -58)
    c1:SetPoint("TOPRIGHT", -14, -58)
    placePair(c1, {
        { label = "Enable Roll Manager", key = "enabled" },
        { label = "Auto-Popup in Party / Raid", key = "popupInGroup" },
        { label = "Auto-Popup While Solo", key = "popupSolo" },
        { label = "Full Window Out of Combat Only", key = "outOfCombatBigOnly" },
        { label = "Always Show Mini Roller", key = "alwaysShowMini" },
        { label = "Auto-Close When Finished", key = "autoCloseFinished" },
        { label = "Hide Blizzard Roll Frames", key = "hideBlizzardFrames" },
        { label = "Skip BoP Confirmation Prompts", key = "autoConfirmBoP", tip = "Automatically confirms Bind on Pickup roll, disenchant, and direct loot confirmation prompts and dismisses Blizzard's confirmation popup." },
        { label = "Auto-Close Delay", key = "autoCloseDelay", step = 1, fmt = function(v) return v .. "s" end },
    }, 30)
    f.sectionCards[#f.sectionCards + 1] = c1

    -- Section 2: Item List & Buttons (8 items = 4 even rows -> 156px)
    local c2 = CreateSectionCard(f, "ITEM LIST & BUTTONS", 156)
    c2:SetPoint("TOPLEFT", c1, "BOTTOMLEFT", 0, -10)
    c2:SetPoint("TOPRIGHT", c1, "BOTTOMRIGHT", 0, -10)
    placePair(c2, {
        { label = "Show Countdown Timer Bar", key = "showTimerBar" },
        { label = "Show BoP Badge", key = "showBoPBadge" },
        { label = "Show Disenchant Button", key = "showDisenchant" },
        { label = "Fade Completed Items", key = "fadeCompleted" },
        { label = "Hide Completed Items", key = "hideCompleted" },
        { label = "Auto-Select Newest Item", key = "autoSelectNewest" },
        { label = "Compact Item Rows", key = "compactRows" },
        { label = "Use Compact Mini", key = "compactMini" },
    }, 30)
    f.sectionCards[#f.sectionCards + 1] = c2

    -- Section 3: Party Roll Status Pane (5 items = 3 rows -> 126px)
    local c3 = CreateSectionCard(f, "PARTY ROLL STATUS PANE", 126)
    c3:SetPoint("TOPLEFT", c2, "BOTTOMLEFT", 0, -10)
    c3:SetPoint("TOPRIGHT", c2, "BOTTOMRIGHT", 0, -10)
    placePair(c3, {
        { label = "Class-Colored Names", key = "classColorNames" },
        { label = "Show Vote Tally Bar", key = "showTallyBar" },
        { label = "Show Passed Members", key = "showPassedMembers" },
        { label = "Sort by Highest Roll", key = "sortByRoll" },
        { label = "Show Offline Members", key = "showOffline" },
    }, 30)
    f.sectionCards[#f.sectionCards + 1] = c3

    -- Section 4: Window & Scales (2x2 switches + 3-column recessed scale bar -> 160px)
    local c4 = CreateSectionCard(f, "WINDOW & SCALES", 160)
    c4:SetPoint("TOPLEFT", c3, "BOTTOMLEFT", 0, -10)
    c4:SetPoint("TOPRIGHT", c3, "BOTTOMRIGHT", 0, -10)
    placePair(c4, {
        { label = "Lock Window Position", key = "locked" },
        { label = "Lock Mini Roller Position", key = "miniLocked" },
        { label = "Close Mini When Full Opens", key = "closeMiniOnFull" },
        { label = "Escape Closes Windows", key = "escapeCloses" },
    }, 30)
    local div4 = Solid(c4, C.border[1], C.border[2], C.border[3], 0.70, "BORDER", 1)
    div4:SetPoint("TOPLEFT", 14, -92)
    div4:SetPoint("TOPRIGHT", -14, -92)
    div4:SetHeight(1)
    local st1 = CreateScaleTile(c4, "FULL WINDOW", "fullScale")
    st1:SetPoint("TOPLEFT", 14, -100)
    local st2 = CreateScaleTile(c4, "MINI ROLLER", "miniScale")
    st2:SetPoint("TOPLEFT", 211, -100)
    local st3 = CreateScaleTile(c4, "SETTINGS / HIST", "settingsScale")
    st3:SetPoint("TOPLEFT", 408, -100)
    f.sectionCards[#f.sectionCards + 1] = c4

    -- Bottom Action Buttons (5 buttons cleanly spaced across 612px)
    local b1 = FlatButton(f, 106, 28, "Test Full (1)", function() R.SimulateRoll(1, false, false) end)
    b1:SetPoint("BOTTOMLEFT", 14, 14)
    local b2 = FlatButton(f, 112, 28, "Test Burst (5)", function() R.SimulateRoll(5, false, false) end)
    b2:SetPoint("LEFT", b1, "RIGHT", 8, 0)
    local b3 = FlatButton(f, 112, 28, "Test Mini (5)", function() R.SimulateRoll(5, false, true) end)
    b3:SetPoint("LEFT", b2, "RIGHT", 8, 0)
    local b4 = FlatButton(f, 110, 28, "Open History", function() R.OpenHistory() end)
    b4:SetPoint("LEFT", b3, "RIGHT", 8, 0)
    local b5 = FlatButton(f, 124, 28, "Reset Positions", function()
        if R.db then
            R.db.point, R.db.x, R.db.y = "CENTER", 0, 0
            R.db.miniPoint, R.db.miniX, R.db.miniY = "BOTTOM", 0, 230
        end
        if mainFrame then
            mainFrame:ClearAllPoints()
            mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        if miniFrame then
            miniFrame:ClearAllPoints()
            miniFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 230)
        end
    end)
    b5:SetPoint("BOTTOMRIGHT", -14, 14)
    return f
end

function R.RefreshSettings()
    SyncEscapeState()
    if mainFrame and mainFrame.resizeGrip then
        if R.db and R.db.locked then mainFrame.resizeGrip:Hide() else mainFrame.resizeGrip:Show() end
    end
    if not settingsFrame then return end
    if settingsFrame.autopassBtn and R.CountActiveAutopassRules then
        local activeN = R.CountActiveAutopassRules()
        settingsFrame.autopassBtn.txt:SetText(activeN > 0 and ("Autopass (" .. activeN .. ")") or "Autopass...")
        settingsFrame.autopassBtn:SetActive(activeN > 0)
    end
    if settingsFrame.autogreedBtn and R.CountActiveAutogreedRules then
        local activeG = R.CountActiveAutogreedRules()
        settingsFrame.autogreedBtn.txt:SetText(activeG > 0 and ("AutoGreed (" .. activeG .. ")") or "AutoGreed...")
        settingsFrame.autogreedBtn:SetActive(activeG > 0)
    end
    for _, c in ipairs(toggleControls) do c:Refresh() end
    for _, c in ipairs(stepperControls) do c:Refresh() end
end

function R.OpenSettings()
    local f = EnsureSettingsWindow()
    R.ApplyWindowScale()
    f:Show()
    R.RefreshSettings()
end

-- ============================================================================
-- 4. AUTOPASS & AUTOGREED SUB-SETTINGS WINDOWS (ALL RULES DEFAULT OFF)
-- ============================================================================
local autopassFrame = nil
local autogreedFrame = nil

local RARITY_PILL_W = { [1] = 56, [2] = 68, [3] = 42, [4] = 42, [5] = 68 }

local function CreateRarityPill(parent, f, w, h, q, label, getFn, onClickFn)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(w, h)
    btn.bg = Solid(btn, C.card[1], C.card[2], C.card[3], 1)
    btn.bg:SetAllPoints()
    btn.bdr = Border(btn, C.border[1], C.border[2], C.border[3], 0.85)
    btn.txt = Label(btn, 10, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    btn.txt:SetPoint("CENTER", 0, 0)
    btn.txt:SetText(label)
    local qr, qg, qb = QualityRGB(q)
    btn._hovered = false
    function btn:Refresh()
        local on = getFn() == true
        if on then
            self.bg:SetVertexColor(qr * 0.24, qg * 0.24, qb * 0.24, 1)
            self.bdr:SetColor(qr, qg, qb, 1)
            self.txt:SetTextColor(qr, qg, qb)
        elseif self._hovered then
            self.bg:SetVertexColor(0.095, 0.105, 0.130, 1)
            self.bdr:SetColor(qr * 0.65, qg * 0.65, qb * 0.65, 0.95)
            self.txt:SetTextColor(qr * 0.85, qg * 0.85, qb * 0.85)
        else
            self.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 1)
            self.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.80)
            self.txt:SetTextColor(qr * 0.58, qg * 0.58, qb * 0.58)
        end
    end
    btn:SetScript("OnEnter", function(self) self._hovered = true; self:Refresh() end)
    btn:SetScript("OnLeave", function(self) self._hovered = false; self:Refresh() end)
    btn:SetScript("OnClick", function() onClickFn() end)
    f._pillControls[#f._pillControls + 1] = btn
    return btn
end

local function CreateBindBadgeBtn(parent, f, cfg, kind, spec, bindSpec)
    local bKey = bindSpec.key
    local isBoP = (bKey == "bop")
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(32, 18)
    btn.bg = Solid(btn, C.card[1], C.card[2], C.card[3], 1)
    btn.bg:SetAllPoints()
    btn.bdr = Border(btn, C.border[1], C.border[2], C.border[3], 0.85)
    btn.txt = Label(btn, 9, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    btn.txt:SetPoint("CENTER", 0, 0)
    btn.txt:SetText(bindSpec.label)
    btn._hovered = false
    function btn:Refresh()
        local anyOn = cfg.hasAnyGear(kind, spec.key, bKey)
        if anyOn then
            if isBoP then
                self.bg:SetVertexColor(C.bopBg[1], C.bopBg[2], C.bopBg[3], 1)
                self.bdr:SetColor(C.bopBrd[1], C.bopBrd[2], C.bopBrd[3], 1)
                self.txt:SetTextColor(C.bopTxt[1], C.bopTxt[2], C.bopTxt[3])
            else
                self.bg:SetVertexColor(0.030, 0.155, 0.240, 1)
                self.bdr:SetColor(0.08, 0.78, 1.00, 1)
                self.txt:SetTextColor(0.20, 0.88, 1.00)
            end
        elseif self._hovered then
            self.bg:SetVertexColor(0.095, 0.105, 0.130, 1)
            self.bdr:SetColor(0.45, 0.50, 0.60, 0.95)
            self.txt:SetTextColor(0.90, 0.92, 0.96)
        else
            self.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 1)
            self.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.70)
            if isBoP then
                self.txt:SetTextColor(0.66, 0.42, 0.44)
            else
                self.txt:SetTextColor(0.44, 0.62, 0.70)
            end
        end
    end
    btn:SetScript("OnEnter", function(self)
        self._hovered = true
        self:Refresh()
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(spec.label .. " (" .. bindSpec.label .. ")", 1, 1, 1)
        GameTooltip:AddLine("Click to toggle all 5 " .. bindSpec.label .. " rarities for " .. spec.label .. " on this character.", 0.78, 0.82, 0.88, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self)
        self._hovered = false
        self:Refresh()
        if GameTooltip then GameTooltip:Hide() end
    end)
    btn:SetScript("OnClick", function()
        cfg.toggleGearRow(kind, spec.key, bKey)
    end)
    f._bindControls[#f._bindControls + 1] = btn
    return btn
end

local function CreateGearMatrixRow(parent, f, cfg, kind, spec, yOffset, leftX, showDivider)
    local block = CreateFrame("Frame", nil, parent)
    block:SetSize(420, 45)
    block:SetPoint("TOPLEFT", leftX or 12, yOffset)

    local lblBtn = CreateFrame("Button", nil, block)
    lblBtn:SetSize(88, 39)
    lblBtn:SetPoint("TOPLEFT", 0, 0)
    lblBtn.txt = Label(lblBtn, 11, C.text[1], C.text[2], C.text[3], "LEFT")
    lblBtn.txt:SetPoint("LEFT", 0, 0)
    lblBtn.txt:SetPoint("RIGHT", 0, 0)
    lblBtn.txt:SetText(spec.label)
    lblBtn.txt:SetWordWrap(false)
    function lblBtn:Refresh()
        local anyOn = cfg.hasAnyGear(kind, spec.key, nil)
        if anyOn then
            self.txt:SetTextColor(1.00, 1.00, 1.00)
        else
            self.txt:SetTextColor(C.text[1], C.text[2], C.text[3])
        end
    end
    lblBtn:SetScript("OnClick", function()
        cfg.toggleGearRow(kind, spec.key, nil)
    end)
    lblBtn:SetScript("OnEnter", function(self)
        self.txt:SetTextColor(1, 1, 1)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(spec.label, 1, 1, 1)
        local extra = (kind == "armor" and spec.key == "cloth")
            and "Click to toggle all BoP & BoE rarities on this character. Cloaks are always excluded."
            or "Click to toggle all BoP & BoE rarities on this character."
        GameTooltip:AddLine(extra, 0.78, 0.82, 0.88, true)
        GameTooltip:Show()
    end)
    lblBtn:SetScript("OnLeave", function(self)
        self:Refresh()
        if GameTooltip then GameTooltip:Hide() end
    end)
    f._rowControls[#f._rowControls + 1] = lblBtn
    f.gearRowBtns[kind][spec.key] = lblBtn

    f.gearPills[kind][spec.key] = {}
    f.gearBindBtns[kind][spec.key] = {}
    for bIdx, bSpec in ipairs(R.AUTOPASS_BINDS) do
        local subY = (bIdx == 1) and 0 or -21
        local bKey = bSpec.key
        local bBtn = CreateBindBadgeBtn(block, f, cfg, kind, spec, bSpec)
        bBtn:SetPoint("TOPLEFT", 92, subY)
        f.gearBindBtns[kind][spec.key][bKey] = bBtn

        f.gearPills[kind][spec.key][bKey] = {}
        local px = 130
        for _, rSpec in ipairs(R.AUTOPASS_RARITIES) do
            local pw = RARITY_PILL_W[rSpec.q] or 56
            local q = rSpec.q
            local pill = CreateRarityPill(block, f, pw, 18, q, rSpec.label,
                function() return cfg.getGear(kind, spec.key, bKey, q) end,
                function()
                    cfg.setGear(kind, spec.key, bKey, q, not cfg.getGear(kind, spec.key, bKey, q))
                end
            )
            pill:SetPoint("TOPLEFT", px, subY)
            f.gearPills[kind][spec.key][bKey][q] = pill
            px = px + pw + 3
        end
    end

    if showDivider then
        local sep = Solid(block, 0.18, 0.20, 0.25, 0.55, "BORDER", 1)
        sep:SetPoint("TOPLEFT", 0, -42)
        sep:SetPoint("TOPRIGHT", 0, -42)
        sep:SetHeight(1)
    end
    return block
end

local function CreateRecipeBindBtn(parent, f, cfg, spec, bindSpec)
    local bKey = bindSpec.key
    local isBoP = (bKey == "bop")
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(34, 20)
    btn.bg = Solid(btn, C.card[1], C.card[2], C.card[3], 1)
    btn.bg:SetAllPoints()
    btn.bdr = Border(btn, C.border[1], C.border[2], C.border[3], 0.85)
    btn.txt = Label(btn, 9, C.sub[1], C.sub[2], C.sub[3], "CENTER")
    btn.txt:SetPoint("CENTER", 0, 0)
    btn.txt:SetText(bindSpec.label)
    btn._hovered = false
    function btn:Refresh()
        local on = cfg.getRecipe(spec.key, bKey)
        if on then
            if isBoP then
                self.bg:SetVertexColor(C.bopBg[1], C.bopBg[2], C.bopBg[3], 1)
                self.bdr:SetColor(C.bopBrd[1], C.bopBrd[2], C.bopBrd[3], 1)
                self.txt:SetTextColor(C.bopTxt[1], C.bopTxt[2], C.bopTxt[3])
            else
                self.bg:SetVertexColor(0.030, 0.155, 0.240, 1)
                self.bdr:SetColor(0.08, 0.78, 1.00, 1)
                self.txt:SetTextColor(0.20, 0.88, 1.00)
            end
        elseif self._hovered then
            self.bg:SetVertexColor(0.095, 0.105, 0.130, 1)
            self.bdr:SetColor(0.45, 0.50, 0.60, 0.95)
            self.txt:SetTextColor(0.90, 0.92, 0.96)
        else
            self.bg:SetVertexColor(C.card[1], C.card[2], C.card[3], 1)
            self.bdr:SetColor(C.border[1], C.border[2], C.border[3], 0.70)
            if isBoP then
                self.txt:SetTextColor(0.66, 0.42, 0.44)
            else
                self.txt:SetTextColor(0.44, 0.62, 0.70)
            end
        end
    end
    btn:SetScript("OnEnter", function(self)
        self._hovered = true
        self:Refresh()
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(spec.label .. " (" .. bindSpec.label .. ")", 1, 1, 1)
        GameTooltip:AddLine(cfg.actionVerb .. " " .. bindSpec.label .. " " .. spec.label .. " on this character.", 0.78, 0.82, 0.88, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self)
        self._hovered = false
        self:Refresh()
        if GameTooltip then GameTooltip:Hide() end
    end)
    btn:SetScript("OnClick", function()
        cfg.setRecipe(spec.key, bKey, not cfg.getRecipe(spec.key, bKey))
    end)
    f._recipeBindControls[#f._recipeBindControls + 1] = btn
    return btn
end

local function CreateRecipeMatrixRow(parent, f, cfg, spec, xOffset, yOffset)
    local cell = CreateFrame("Frame", nil, parent)
    cell:SetSize(227, 26)
    cell:SetPoint("TOPLEFT", xOffset, yOffset)

    local lblBtn = CreateFrame("Button", nil, cell)
    lblBtn:SetSize(146, 22)
    lblBtn:SetPoint("TOPLEFT", 0, -2)
    lblBtn.txt = Label(lblBtn, 11, C.text[1], C.text[2], C.text[3], "LEFT")
    lblBtn.txt:SetPoint("LEFT", 0, 0)
    lblBtn.txt:SetPoint("RIGHT", 0, 0)
    lblBtn.txt:SetText(spec.label)
    lblBtn.txt:SetWordWrap(false)
    function lblBtn:Refresh()
        local anyOn = cfg.hasAnyRecipe(spec.key)
        if anyOn then
            self.txt:SetTextColor(1.00, 1.00, 1.00)
        else
            self.txt:SetTextColor(C.text[1], C.text[2], C.text[3])
        end
    end
    lblBtn:SetScript("OnClick", function()
        cfg.toggleRecipeRow(spec.key)
    end)
    lblBtn:SetScript("OnEnter", function(self)
        self.txt:SetTextColor(1, 1, 1)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(spec.label, 1, 1, 1)
        GameTooltip:AddLine("Click to toggle both BoP and BoE " .. spec.label .. " on this character.", 0.78, 0.82, 0.88, true)
        GameTooltip:Show()
    end)
    lblBtn:SetScript("OnLeave", function(self)
        self:Refresh()
        if GameTooltip then GameTooltip:Hide() end
    end)
    f._recipeRowControls[#f._recipeRowControls + 1] = lblBtn
    f.recipeRowBtns[spec.key] = lblBtn

    f.recipeBindBtns[spec.key] = {}
    for bIdx, bSpec in ipairs(R.AUTOPASS_BINDS) do
        local bx = (bIdx == 1) and 150 or 188
        local bBtn = CreateRecipeBindBtn(cell, f, cfg, spec, bSpec)
        bBtn:SetPoint("TOPLEFT", bx, -3)
        f.recipeBindBtns[spec.key][bSpec.key] = bBtn
    end
    return cell
end

local function BuildAutoRuleWindow(cfg)
    local f = CreateShellWindow(cfg.globalName, 980, 746, cfg.windowTitle, "0 active")
    f._cfg = cfg
    f.sectionCards = {}
    f.leftCards = {}
    f.rightCards = {}
    f.toggles = {}
    f.gearPills = { armor = {}, weapon = {} }
    f.gearRowBtns = { armor = {}, weapon = {} }
    f.gearBindBtns = { armor = {}, weapon = {} }
    f.recipeRowBtns = {}
    f.recipeBindBtns = {}
    f._pillControls = {}
    f._rowControls = {}
    f._bindControls = {}
    f._recipeBindControls = {}
    f._recipeRowControls = {}

    local note = Label(f, 10, C.sub[1], C.sub[2], C.sub[3], "LEFT")
    note:SetPoint("TOPLEFT", 16, -52)
    note:SetPoint("TOPRIGHT", -16, -52)
    note:SetText(cfg.topNote)

    -- Left Column (x = 14, width = 450): Rarity (122) + 10 + Armor BoP/BoE (278) + 10 + Category & Level (202) = 622 (bottom 694)
    local c1 = CreateSectionCard(f, cfg.headingPrefix .. " BY ITEM RARITY", 122)
    c1:SetWidth(450)
    c1:SetPoint("TOPLEFT", 14, -72)
    local rarities = {
        { label = "Poor (Grey)", key = cfg.prefix .. "Poor", col = QUALITY_RGB[0] },
        { label = "Common (White)", key = cfg.prefix .. "Common", col = QUALITY_RGB[1] },
        { label = "Uncommon (Green)", key = cfg.prefix .. "Uncommon", col = QUALITY_RGB[2] },
        { label = "Rare (Blue)", key = cfg.prefix .. "Rare", col = QUALITY_RGB[3] },
        { label = "Epic (Purple)", key = cfg.prefix .. "Epic", col = QUALITY_RGB[4] },
        { label = "Legendary (Orange)", key = cfg.prefix .. "Legendary", col = QUALITY_RGB[5] },
    }
    for idx, spec in ipairs(rarities) do
        local col = (idx - 1) % 2
        local r = floor((idx - 1) / 2)
        local sw = CreateTeslaSwitch(c1, spec.label, spec.key, spec.col, 198)
        sw:SetPoint("TOPLEFT", 14 + col * 212, -(28 + r * 30))
        f.toggles[spec.key] = sw
    end
    f.sectionCards[#f.sectionCards + 1] = c1
    f.leftCards[#f.leftCards + 1] = c1

    -- Card 2: Armor Type — BoP & BoE (Cloth, Leather, Mail, Plate, Shields)
    local cArmor = CreateSectionCard(f, cfg.headingPrefix .. " BY ARMOR TYPE — BoP & BoE", 278)
    cArmor:SetWidth(450)
    cArmor:SetPoint("TOPLEFT", c1, "BOTTOMLEFT", 0, -10)
    for i, spec in ipairs(R.AUTOPASS_ARMOR_TYPES) do
        CreateGearMatrixRow(cArmor, f, cfg, "armor", spec, -(28 + (i - 1) * 45), 12, i < #R.AUTOPASS_ARMOR_TYPES)
    end
    local armorNote = Label(cArmor, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    armorNote:SetPoint("TOPLEFT", 14, -256)
    armorNote:SetPoint("TOPRIGHT", -14, -256)
    armorNote:SetText("Click type for BoP+BoE, or BoP/BoE for all 5 rarities. Cloaks always excluded.")
    f.sectionCards[#f.sectionCards + 1] = cArmor
    f.leftCards[#f.leftCards + 1] = cArmor

    -- Card 3: Category & Level (Crafting, Junk, Food, Water, Lockboxes, Craftsman's Writs, Crafting Crates + Low Level with Gap)
    local c2 = CreateSectionCard(f, cfg.headingPrefix .. " BY CATEGORY & LEVEL", 202)
    c2:SetWidth(450)
    c2:SetPoint("TOPLEFT", cArmor, "BOTTOMLEFT", 0, -10)
    local cats = {
        { label = "Crafting Items",    key = cfg.prefix .. "Crafting" },
        { label = "Junk",              key = cfg.prefix .. "Junk" },
        { label = "Food",              key = cfg.prefix .. "Food" },
        { label = "Water",             key = cfg.prefix .. "Water" },
        { label = "Lockboxes",         key = cfg.prefix .. "Lockboxes", tip = "Locked lockboxes, junkboxes, and locked chests (e.g. Iron, Steel, Thorium Lockbox)." },
        { label = "Craftsman's Writs", key = cfg.prefix .. "Writs",     tip = "Sealed Apprentice/Journeyman/Expert/Artisan Writs and Craftsman's Writs." },
        { label = "Crafting Crates",   key = cfg.prefix .. "Crates",    tip = "Waylaid Crates, Waylaid Supplies, and crafting supply crates." },
    }
    for idx, spec in ipairs(cats) do
        local col = (idx - 1) % 2
        local r = floor((idx - 1) / 2)
        local sw = CreateTeslaSwitch(c2, spec.label, spec.key, nil, 198, spec.tip)
        sw:SetPoint("TOPLEFT", 14 + col * 212, -(28 + r * 26))
        f.toggles[spec.key] = sw
    end

    local div = Solid(c2, C.border[1], C.border[2], C.border[3], 0.70, "BORDER", 1)
    div:SetPoint("TOPLEFT", 14, -134)
    div:SetPoint("TOPRIGHT", -14, -134)
    div:SetHeight(1)

    local lowKey = cfg.prefix .. "LowLevel"
    local lowSw = CreateTeslaSwitch(c2, "Low Level Items", lowKey, nil, 196)
    lowSw:SetPoint("TOPLEFT", 14, -142)
    f.toggles[lowKey] = lowSw

    local gapStep = CreateAlloyStepper(c2, "Level Gap", cfg.levelGapKey, 1, function(v) return tostring(v or 12) .. " lvls" end, 68)
    gapStep:SetPoint("TOPLEFT", 226, -141)

    local lowNote = Label(c2, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    lowNote:SetPoint("TOPLEFT", 14, -172)
    lowNote:SetPoint("TOPRIGHT", -14, -172)
    f.lowNote = lowNote
    f.sectionCards[#f.sectionCards + 1] = c2
    f.leftCards[#f.leftCards + 1] = c2

    -- Right Column (x = 476, width = 490): Weapon BoP/BoE (426) + 10 + Crafting Recipes BoP/BoE (186) = 622 (flush bottom 694)
    local cWeapon = CreateSectionCard(f, cfg.headingPrefix .. " BY WEAPON TYPE — BoP & BoE", 426)
    cWeapon:SetWidth(490)
    cWeapon:SetPoint("TOPLEFT", 476, -72)
    local weaponWell = CreateScrollWell(cWeapon)
    weaponWell:SetPoint("TOPLEFT", 10, -28)
    weaponWell:SetPoint("BOTTOMRIGHT", -10, 26)
    for i, spec in ipairs(R.AUTOPASS_WEAPON_TYPES) do
        CreateGearMatrixRow(weaponWell.content, f, cfg, "weapon", spec, -(2 + (i - 1) * 45), 2, i < #R.AUTOPASS_WEAPON_TYPES)
    end
    f.weaponWell = weaponWell
    f._weaponContentH = #R.AUTOPASS_WEAPON_TYPES * 45 + 4
    weaponWell:UpdateScroll(f._weaponContentH)

    local weaponNote = Label(cWeapon, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    weaponNote:SetPoint("BOTTOMLEFT", 14, 8)
    weaponNote:SetPoint("BOTTOMRIGHT", -14, 8)
    weaponNote:SetText("Scroll for all 15 weapon types. Saved per character; click type or BoP/BoE to toggle.")
    f.sectionCards[#f.sectionCards + 1] = cWeapon
    f.rightCards[#f.rightCards + 1] = cWeapon

    local cRecipe = CreateSectionCard(f, cfg.headingPrefix .. " BY CRAFTING RECIPES — BoP & BoE", 186)
    cRecipe:SetWidth(490)
    cRecipe:SetPoint("TOPLEFT", cWeapon, "BOTTOMLEFT", 0, -10)
    for i, spec in ipairs(R.AUTOPASS_RECIPE_TYPES) do
        local col = (i <= 4) and 0 or 1
        local r = (i - 1) % 4
        CreateRecipeMatrixRow(cRecipe, f, cfg, spec, 12 + col * 239, -(28 + r * 30))
    end
    local recipeNote = Label(cRecipe, 10, C.muted[1], C.muted[2], C.muted[3], "LEFT")
    recipeNote:SetPoint("TOPLEFT", 14, -158)
    recipeNote:SetPoint("TOPRIGHT", -14, -158)
    recipeNote:SetText("Saved per character. Click tradeskill for BoP+BoE, or toggle BoP/BoE individually. Class books excluded.")
    f.sectionCards[#f.sectionCards + 1] = cRecipe
    f.rightCards[#f.rightCards + 1] = cRecipe

    local resetBtn = FlatButton(f, 118, 28, "Reset All Off", function()
        cfg.resetFn()
    end)
    resetBtn:SetPoint("BOTTOMLEFT", 14, 12)
    f.resetBtn = resetBtn
    local doneBtn = FlatButton(f, 92, 28, "Done", function() f:Hide() end)
    doneBtn:SetPoint("BOTTOMRIGHT", -14, 12)
    f.doneBtn = doneBtn
    return f
end

local function RefreshAutoRuleWindow(f)
    SyncEscapeState()
    if not f then return end
    local cfg = f._cfg
    local activeN = cfg.countFn()
    f.versionPill.txt:SetText(activeN .. " active")
    local gap = (R.db and R.db[cfg.levelGapKey]) or 12
    f.lowNote:SetText(string.format(cfg.lowNoteFmt, gap))
    for _, c in ipairs(toggleControls) do c:Refresh() end
    for _, c in ipairs(stepperControls) do c:Refresh() end
    for _, c in ipairs(f._pillControls) do c:Refresh() end
    for _, c in ipairs(f._rowControls) do c:Refresh() end
    for _, c in ipairs(f._bindControls) do c:Refresh() end
    for _, c in ipairs(f._recipeBindControls) do c:Refresh() end
    for _, c in ipairs(f._recipeRowControls) do c:Refresh() end
    if f.weaponWell and f._weaponContentH then
        f.weaponWell:UpdateScroll(f._weaponContentH)
    end
end

local function EnsureAutopassWindow()
    if autopassFrame then return autopassFrame end
    local f = BuildAutoRuleWindow({
        globalName = "ArchmageXRollManagerAutopass",
        windowTitle = "ROLL MANAGER — AUTOPASS",
        headingPrefix = "AUTO-PASS",
        prefix = "autopass",
        levelGapKey = "autopassLevelGap",
        actionVerb = "Auto-pass",
        topNote = "All rules default OFF. Auto-passed items skip Mini, print a loud chat alert with item link, and log Pass. Armor, Weapon & Recipe BoP/BoE rules save per character.",
        lowNoteFmt = "Auto-passes equippable gear at least %d levels below your level (overrides rarity rules).",
        countFn = function() return R.CountActiveAutopassRules and R.CountActiveAutopassRules() or 0 end,
        resetFn = function() if R.ResetAutopassRules then R.ResetAutopassRules() end end,
        getGear = function(k, t, b, q) return R.GetGearAutopass and R.GetGearAutopass(k, t, b, q) end,
        hasAnyGear = function(k, t, b) return R.HasAnyGearAutopass and R.HasAnyGearAutopass(k, t, b) end,
        setGear = function(k, t, b, q, v) if R.SetGearAutopass then R.SetGearAutopass(k, t, b, q, v) end end,
        toggleGearRow = function(k, t, b) if R.ToggleGearAutopassRow then R.ToggleGearAutopassRow(k, t, b) end end,
        getRecipe = function(p, b) return R.GetRecipeAutopass and R.GetRecipeAutopass(p, b) end,
        hasAnyRecipe = function(p) return R.HasAnyRecipeAutopass and R.HasAnyRecipeAutopass(p) end,
        setRecipe = function(p, b, v) if R.SetRecipeAutopass then R.SetRecipeAutopass(p, b, v) end end,
        toggleRecipeRow = function(p) if R.ToggleRecipeAutopassRow then R.ToggleRecipeAutopassRow(p) end end,
    })
    R.autopassFrame = f
    autopassFrame = f
    return f
end

local function EnsureAutogreedWindow()
    if autogreedFrame then return autogreedFrame end
    local f = BuildAutoRuleWindow({
        globalName = "ArchmageXRollManagerAutogreed",
        windowTitle = "ROLL MANAGER — AUTOGREED",
        headingPrefix = "AUTO-GREED",
        prefix = "autogreed",
        levelGapKey = "autogreedLevelGap",
        actionVerb = "Auto-greed",
        topNote = "All rules default OFF. AutoGreed overrides Autopass on conflicts; auto-greeded items skip Mini, print a loud chat alert with link, and roll Greed. Gear & Recipe rules save per character.",
        lowNoteFmt = "Auto-greeds equippable gear at least %d levels below your level (overrides rarity rules).",
        countFn = function() return R.CountActiveAutogreedRules and R.CountActiveAutogreedRules() or 0 end,
        resetFn = function() if R.ResetAutogreedRules then R.ResetAutogreedRules() end end,
        getGear = function(k, t, b, q) return R.GetGearAutogreed and R.GetGearAutogreed(k, t, b, q) end,
        hasAnyGear = function(k, t, b) return R.HasAnyGearAutogreed and R.HasAnyGearAutogreed(k, t, b) end,
        setGear = function(k, t, b, q, v) if R.SetGearAutogreed then R.SetGearAutogreed(k, t, b, q, v) end end,
        toggleGearRow = function(k, t, b) if R.ToggleGearAutogreedRow then R.ToggleGearAutogreedRow(k, t, b) end end,
        getRecipe = function(p, b) return R.GetRecipeAutogreed and R.GetRecipeAutogreed(p, b) end,
        hasAnyRecipe = function(p) return R.HasAnyRecipeAutogreed and R.HasAnyRecipeAutogreed(p) end,
        setRecipe = function(p, b, v) if R.SetRecipeAutogreed then R.SetRecipeAutogreed(p, b, v) end end,
        toggleRecipeRow = function(p) if R.ToggleRecipeAutogreedRow then R.ToggleRecipeAutogreedRow(p) end end,
    })
    R.autogreedFrame = f
    autogreedFrame = f
    return f
end

function R.RefreshAutopass()
    RefreshAutoRuleWindow(autopassFrame)
end

function R.OpenAutopass()
    local f = EnsureAutopassWindow()
    R.ApplyWindowScale()
    f:Show()
    R.RefreshAutopass()
end

function R.RefreshAutogreed()
    RefreshAutoRuleWindow(autogreedFrame)
end

function R.OpenAutogreed()
    local f = EnsureAutogreedWindow()
    R.ApplyWindowScale()
    f:Show()
    R.RefreshAutogreed()
end

function R.ApplyWindowScale()
    local fs = (R.db and R.db.fullScale) or 1.0
    local ms = (R.db and R.db.miniScale) or 1.0
    local ss = (R.db and R.db.settingsScale) or 1.0
    if mainFrame then mainFrame:SetScale(fs) end
    if miniFrame then miniFrame:SetScale(ms) end
    if histFrame then histFrame:SetScale(ss) end
    if settingsFrame then settingsFrame:SetScale(ss) end
    if autopassFrame then autopassFrame:SetScale(ss) end
    if autogreedFrame then autogreedFrame:SetScale(ss) end
    if clearConfirmFrame then clearConfirmFrame:SetScale(ss) end
    SyncEscapeState()
end

function R.RefreshTheme()
    local t = Theme()
    local wins = { mainFrame, histFrame, settingsFrame, autopassFrame, autogreedFrame, clearConfirmFrame }
    for i = 1, 6 do
        local win = wins[i]
        if win then
            win.topRail:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 1)
            win.iconBox.bdr:SetColor(t.accent[1], t.accent[2], t.accent[3], 0.9)
            win.versionPill.bg:SetVertexColor(t.accentPill[1], t.accentPill[2], t.accentPill[3], 1)
            win.versionPill.bdr:SetColor(t.accentEdge[1], t.accentEdge[2], t.accentEdge[3], 0.95)
            win.versionPill.txt:SetTextColor(t.accentHi[1], t.accentHi[2], t.accentHi[3])
            if win.sectionCards then
                for _, sc in ipairs(win.sectionCards) do
                    sc.bar:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 1)
                    sc.hdr:SetTextColor(t.accentHi[1], t.accentHi[2], t.accentHi[3])
                end
            end
        end
    end
    if miniFrame then
        miniFrame.topRail:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 1)
    end
    if mainFrame and mainFrame.resizeGrip then
        mainFrame.resizeGrip:Paint()
    end
    for _, c in ipairs(toggleControls) do c:Refresh() end
    if settingsFrame and settingsFrame.autopassBtn and R.CountActiveAutopassRules then
        local activeN = R.CountActiveAutopassRules()
        settingsFrame.autopassBtn:SetActive(activeN > 0)
    end
    if settingsFrame and settingsFrame.autogreedBtn and R.CountActiveAutogreedRules then
        local activeG = R.CountActiveAutogreedRules()
        settingsFrame.autogreedBtn:SetActive(activeG > 0)
    end
    if histFrame then
        for _, b in ipairs(histFrame.qualBtns or {}) do b:SetActive(b._q == histState.minQuality) end
        for _, b in ipairs(histFrame.outBtns or {}) do b:SetActive(b._o == histState.outcome) end
    end
    R.RefreshMain()
    R.RefreshMini()
    R.RefreshHistory()
    R.RefreshSettings()
    R.RefreshAutopass()
    R.RefreshAutogreed()
end

local syncedTheme = false
function R.SyncTheme()
    local hub = _G.ArchmageX
    if not R._themeCb then
        R._themeCb = function() R.RefreshTheme() end
    end
    if not syncedTheme and hub and type(hub.OnThemeChange) == "function" then
        syncedTheme = true
        pcall(hub.OnThemeChange, hub, R._themeCb)
    end
    R.RefreshTheme()
end

-- Subscribe to ArchmageX Spec Theme changes
R.SyncTheme()
