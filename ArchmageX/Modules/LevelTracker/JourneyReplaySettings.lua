local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("LevelTracker") or _AMX
local unpack = unpack or table.unpack
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local C = PCS.UI.C
local muted = C.muted
local paintedStages={"Stitched zones","Continents, zones","Overview, continents, zones","Overview, continents, zones"}
local terrainStages={"Stitched zones","Stitched zones, terrain","Continents, zones, terrain","Overview, continents, zones, terrain"}

-- Journey View per-event Sound Effects engine & dynamic client Sound Library.
local SOUND_CHANNELS = {"Master", "SFX", "Dialog"}
local VALID_CHANNELS = {Master = true, SFX = true, Dialog = true}
local EVENT_COOLDOWN = 0.12
local BURST_WINDOW = 0.05
local BURST_CAP = 3

local lastPreviewHandle = nil
local lastEventSoundAt = {}
local burstWindowStart = 0
local burstWindowCount = 0
local cachedLibrary = nil

local function FormatSoundKey(raw)
    local spaced = raw:gsub("_+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    local words = {}
    for w in spaced:gmatch("%S+") do
        words[#words + 1] = w:sub(1, 1):upper() .. w:sub(2):lower()
    end
    return #words > 0 and table.concat(words, " ") or raw
end

local function ClampVolume(v)
    if not PCS.Number(v) then return 1 end
    return math.max(0, math.min(1, math.floor(v / 0.05 + 0.5) * 0.05))
end

local function ValidEventKey(key)
    if not (PCS.Public(key) and type(key) == "string" and key ~= "") then return false end
    for _, def in ipairs(PCS.levelMilestoneTypes) do
        if def.key == key then return true end
    end
    return false
end

local function OrderedMilestoneKinds()
    local order = PCS.db and PCS.db.levelMilestoneOrder
    if type(order) == "table" and #order == #PCS.levelMilestoneTypes then return order end
    local fallback = {}
    for kind = 1, #PCS.levelMilestoneTypes do fallback[kind] = kind end
    return fallback
end

local function LayoutPinChoices(frame)
    if not (frame and frame.pinChoices and frame.pinsPanel) then return end
    if frame.pinsOrderRevision == PCS.levelMilestoneFilterRevision then return end
    for i, kind in ipairs(OrderedMilestoneKinds()) do
        local def = PCS.levelMilestoneTypes[kind]
        local choice = def and frame.pinChoices[def.key]
        if choice then
            local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
            local x, y = 16 + col * 171, -93 - row * 31
            choice:ClearAllPoints()
            choice:SetPoint("TOPLEFT", frame.pinsPanel, "TOPLEFT", x, y)
        end
    end
    frame.pinsOrderRevision = PCS.levelMilestoneFilterRevision
end

function PCS.StopJourneyPreviewSound()
    if lastPreviewHandle and type(StopSound) == "function" then
        pcall(StopSound, lastPreviewHandle)
    end
    lastPreviewHandle = nil
end

function PCS.ResetJourneySoundThrottle()
    lastEventSoundAt = {}
    burstWindowStart = 0
    burstWindowCount = 0
end

function PCS.PlayJourneySound(soundID, volume, channel, isPreview)
    if not (PCS.Number(soundID) and soundID > 0 and soundID == math.floor(soundID)) then return false end
    local vol = PCS.Number(volume) and math.max(0, math.min(1, volume)) or 1
    if vol <= 0 then return false end
    local ch = VALID_CHANNELS[channel] and channel
        or (PCS.db and VALID_CHANNELS[PCS.db.journeySoundChannel] and PCS.db.journeySoundChannel)
        or "Master"
    if isPreview then PCS.StopJourneyPreviewSound() end
    local ok, played, handle
    if C_Sound and type(C_Sound.PlaySound) == "function" then
        ok, played, handle = pcall(C_Sound.PlaySound, soundID, ch, false, false, nil, vol)
    elseif type(PlaySound) == "function" then
        ok, played, handle = pcall(PlaySound, soundID, ch)
    else
        return false
    end
    if not ok or played == false then return false end
    if isPreview and PCS.Number(handle) then
        lastPreviewHandle = handle
    end
    return true
end

function PCS.PlayJourneyEventSound(kind)
    if not (PCS.db and type(PCS.db.journeyEventSounds) == "table") then return false end
    local def = PCS.levelMilestoneTypes[kind]
    if not def then return false end
    local cfg = PCS.db.journeyEventSounds[def.key]
    if not (type(cfg) == "table" and PCS.Number(cfg.id) and cfg.id > 0) then return false end
    local vol = PCS.Number(cfg.volume) and cfg.volume or 1
    if vol <= 0 then return false end

    local now = PCS.Read(GetTime) or 0
    local prev = lastEventSoundAt[def.key]
    if prev and now >= prev and (now - prev) < EVENT_COOLDOWN then
        return false
    end
    if now >= burstWindowStart and (now - burstWindowStart) < BURST_WINDOW then
        if burstWindowCount >= BURST_CAP then return false end
        burstWindowCount = burstWindowCount + 1
    else
        burstWindowStart = now
        burstWindowCount = 1
    end
    lastEventSoundAt[def.key] = now
    return PCS.PlayJourneySound(cfg.id, vol, nil, false)
end

function PCS.BuildJourneySoundLibrary(forceRebuild)
    if cachedLibrary and not forceRebuild then return cachedLibrary end
    local byID = {}
    local list = {}

    local function AddEntry(id, displayName, rawKey, source)
        if not (PCS.Number(id) and id > 0 and id == math.floor(id)) then return end
        local name = (PCS.Public(displayName) and type(displayName) == "string" and displayName ~= "")
            and displayName:sub(1, 80) or ("SoundKit #" .. id)
        local raw = (PCS.Public(rawKey) and type(rawKey) == "string") and rawKey or ""
        local existing = byID[id]
        if existing then
            local extra = (name:lower() .. " " .. raw:lower())
            if not existing.search:find(raw:lower(), 1, true) then
                existing.search = existing.search .. " " .. extra
            end
            return
        end
        local item = {
            id = id,
            name = name,
            raw = raw,
            source = source or "SOUNDKIT",
            search = (name .. " " .. raw .. " " .. tostring(id)):lower(),
        }
        byID[id] = item
        list[#list + 1] = item
    end

    -- 1. Categorized 12.x CooldownViewer alert sounds (if present in client)
    local cdData = _G.CooldownViewerSoundData
    if PCS.Public(cdData) and type(cdData) == "table" then
        for _, group in pairs(cdData) do
            if PCS.Public(group) and type(group) == "table" then
                for _, item in ipairs(group) do
                    if PCS.Public(item) and type(item) == "table" and PCS.Number(item.soundKitID) then
                        local label = PCS.Public(item.text) and type(item.text) == "string" and item.text ~= ""
                            and item.text or ("Alert #" .. item.soundKitID)
                        AddEntry(item.soundKitID, label, label, "Alerts")
                    end
                end
            end
        end
    end

    -- 2. Full client global SOUNDKIT table
    local sk = _G.SOUNDKIT
    if PCS.Public(sk) and type(sk) == "table" then
        for rawKey, id in pairs(sk) do
            if PCS.Public(rawKey) and type(rawKey) == "string" and PCS.Number(id) and id > 0 and id == math.floor(id) then
                AddEntry(id, FormatSoundKey(rawKey), rawKey, "SOUNDKIT")
            end
        end
    end

    table.sort(list, function(a, b)
        local la, lb = a.name:lower(), b.name:lower()
        if la ~= lb then return la < lb end
        return a.id < b.id
    end)
    cachedLibrary = list
    return list
end

function PCS.FilterJourneySoundLibrary(query, forceRebuild)
    local lib = PCS.BuildJourneySoundLibrary(forceRebuild)
    local q = (type(query) == "string" and query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if q == "" then return lib end
    local tokens = {}
    for tok in q:gmatch("%S+") do tokens[#tokens + 1] = tok end
    local out = {}
    for _, item in ipairs(lib) do
        local matched = true
        for _, tok in ipairs(tokens) do
            if not item.search:find(tok, 1, true) then
                matched = false
                break
            end
        end
        if matched then out[#out + 1] = item end
    end
    return out
end

function PCS.SetJourneyEventSound(eventKey, soundID, soundName, volume)
    if not (PCS.db and ValidEventKey(eventKey)) then return false end
    if not (PCS.Number(soundID) and soundID > 0 and soundID == math.floor(soundID)) then return false end
    if type(PCS.db.journeyEventSounds) ~= "table" then PCS.db.journeyEventSounds = {} end
    local prev = PCS.db.journeyEventSounds[eventKey]
    local vol = volume ~= nil and ClampVolume(volume) or (prev and ClampVolume(prev.volume) or 1)
    local name = (PCS.Public(soundName) and type(soundName) == "string" and soundName ~= "")
        and soundName:sub(1, 80) or ("SoundKit #" .. soundID)
    PCS.db.journeyEventSounds[eventKey] = {id = soundID, name = name, volume = vol}
    PCS.db.journeyEventSoundsSeeded = true
    PCS.db.journeyClassTrainerSoundSeeded = true
    return true
end

function PCS.SetJourneyEventSoundVolume(eventKey, volume)
    if not (PCS.db and type(PCS.db.journeyEventSounds) == "table") then return false end
    local cfg = PCS.db.journeyEventSounds[eventKey]
    if type(cfg) ~= "table" then return false end
    cfg.volume = ClampVolume(volume)
    return true
end

function PCS.ClearJourneyEventSound(eventKey)
    if not (PCS.db and type(PCS.db.journeyEventSounds) == "table") then return false end
    if PCS.db.journeyEventSounds[eventKey] == nil then return false end
    PCS.db.journeyEventSounds[eventKey] = nil
    PCS.db.journeyEventSoundsSeeded = true
    PCS.db.journeyClassTrainerSoundSeeded = true
    return true
end

function PCS.ClearAllJourneyEventSounds()
    if not PCS.db then return end
    PCS.db.journeyEventSounds = {}
    PCS.db.journeyEventSoundsSeeded = true
    PCS.db.journeyClassTrainerSoundSeeded = true
end

function PCS.CycleJourneySoundChannel()
    if not PCS.db then return "Master" end
    local cur = PCS.db.journeySoundChannel or "Master"
    local nextCh = SOUND_CHANNELS[1]
    for i, ch in ipairs(SOUND_CHANNELS) do
        if ch == cur then
            nextCh = SOUND_CHANNELS[(i % #SOUND_CHANNELS) + 1]
            break
        end
    end
    PCS.db.journeySoundChannel = nextCh
    return nextCh
end

local function Label(parent,text,size,x,y,width)
    local label=PCS.UIFont(parent,text,size)
    label:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetTextColor(unpack(muted))
    PCS.PutUI(label,text)
    return label
end

local function Button(parent,text,x,y,width,action)
    local button=PCS.UIButton(parent,text,width,action)
    button:SetHeight(23)
    button:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    return button
end

local function Panel(frame,w,h)
    local p=CreateFrame("Frame",nil,frame)
    p:SetSize(w,h)
    p:SetPoint("CENTER",frame,"CENTER",0,6)
    p:SetFrameLevel(frame.mapOverlay:GetFrameLevel()+20)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    PCS.UIPanel(p,.99,{crown=true,corners=true,headerH=38})
    p:Hide()
    return p
end

local function ArtworkRow(panel,text,y,change,valueWidth)
    Label(panel,text,12,16,y-6,185)
    return {
        down=Button(panel,"-",208,y,26,function() change(-1) end),
        value=Label(panel,"",12,249,y-6,valueWidth or 190),
        up=Button(panel,"+",460,y,26,function() change(1) end),
    }
end

local function SetArtworkRow(row,text,down,up)
    PCS.PutUI(row.value,text)
    row.down:SetEnabled(down)
    row.up:SetEnabled(up)
end

function PCS.InitJourneySettings(frame,rebuild)
    local main=Panel(frame,542,162)
    local events=Panel(frame,580,520)
    local pins=Panel(frame,542,110+math.ceil(#PCS.levelMilestoneTypes/3)*31)
    local trail=Panel(frame,430,246)
    local artwork=Panel(frame,502,339)
    local sounds=Panel(frame,776,486)
    frame.artworkPanel,frame.eventsPanel=artwork,events
    frame.settingsPanel,frame.pinsPanel,frame.trailPanel,frame.soundsPanel=main,pins,trail,sounds
    local mainTitle=PCS.UIFont(main,"JOURNEY SETTINGS",15);mainTitle:SetPoint("TOPLEFT",main,"TOPLEFT",46,-15);mainTitle:SetWidth(340)
    Button(main,"Close",462,-12,64,function() main:Hide() end):SetUIStyle("close")
    local function RefreshMapArt()
        PCS.UpdateJourneySettings(frame)
        frame.detailDirty=true
        PCS.ApplyJourneyReplayMapView(frame)
    end
    Button(main,"Map Artwork…",16,-51,164,function() main:Hide();artwork:Show() end)
    Button(main,"Events & Timeline…",188,-51,165,function()
        main:Hide()
        PCS.RefreshJourneyEventsPanel(frame)
        events:Show()
    end)
    Button(main,"Map Pin Events…",361,-51,165,function() main:Hide();pins:Show() end)
    Button(main,"Trail Settings…",16,-82,164,function() main:Hide();trail:Show() end)
    Button(main,"Sound Effects…",188,-82,165,function()
        main:Hide()
        PCS.RefreshJourneySoundPanel(frame)
        sounds:Show()
    end)
    Button(main,"Export All Data",361,-82,165,PCS.OpenPersonalStatsExport)
    local artTitle=PCS.UIFont(artwork,"MAP ARTWORK",15);artTitle:SetPoint("TOPLEFT",artwork,"TOPLEFT",46,-15);artTitle:SetWidth(340)
    Button(artwork,"Back",422,-12,64,function() artwork:Hide();main:Show() end)
    frame.artworkLayerCount=ArtworkRow(artwork,"Maximum zoom layers",-51,function(delta)
        PCS.SetJourneyMapLayerCount(PCS.db,PCS.db.journeyMapLayerCount+delta)
        RefreshMapArt()
    end)
    frame.artworkStages=Label(artwork,"",11,16,-82,470)
    Label(artwork,"Zone view uses the layers available for the area.",11,16,-99,470)
    frame.artworkBlendWidth=ArtworkRow(artwork,"Blend width",-129,function(delta)
        PCS.SetJourneyMapBlendWidth(PCS.db,PCS.db.journeyMapBlendWidth+delta*5)
        RefreshMapArt()
    end)
    Label(artwork,"Wider blends fade between maps over more of the zoom range.",11,16,-160,470)
    frame.artworkZoneThreshold=ArtworkRow(artwork,"World zone threshold",-194,function(delta)
        local _,_,threshold=PCS.JourneyWorldPaintedStages(PCS.db)
        local grid=threshold*20
        local step=delta>0 and math.floor(grid+1e-6)+1 or math.ceil(grid-1e-6)-1
        PCS.SetJourneyZoneThreshold(PCS.db,step*5)
        RefreshMapArt()
    end,132)
    frame.artworkZoneDefault=Button(artwork,"Reset",386,-194,65,function()
        PCS.SetJourneyZoneThreshold(PCS.db,nil)
        RefreshMapArt()
    end)
    frame.terrainToggle=Button(artwork,"Close-up Terrain: On",16,-233,180,function()
        PCS.db.journeyTerrainAlways=not PCS.db.journeyTerrainAlways
        RefreshMapArt()
    end)
    frame.terrainHint=Label(artwork,"",11,208,-239,278)
    frame.artworkTerrainThreshold=ArtworkRow(artwork,"Terrain threshold",-272,function(delta)
        PCS.SetJourneyTerrainThreshold(PCS.db,PCS.db.journeyTerrainThreshold+delta*5)
        RefreshMapArt()
    end)
    Label(artwork,"Higher thresholds move transitions closer to maximum zoom.",11,16,-303,470)

    frame.recordStatus=Label(main,"",11,16,-127,328)
    local function Interval(delta)
        PCS.SetJourneyRouteInterval(PCS.db.journeyRouteInterval+delta)
        PCS.UpdateJourneySettings(frame)
    end
    Button(main,"-",350,-121,24,function() Interval(-1) end)
    frame.interval=Label(main,"",11,382,-127,94)
    frame.intervalUp=Button(main,"+",499,-121,26,function() Interval(1) end)

    local trailTitle=PCS.UIFont(trail,"JOURNEY TRAIL",15);trailTitle:SetPoint("TOPLEFT",trail,"TOPLEFT",46,-15);trailTitle:SetWidth(295)
    Button(trail,"Back",350,-12,64,function() trail:Hide();main:Show() end)
    local function UpdateTrail()
        PCS.UpdateJourneySettings(frame)
        frame.trailDirty=true
        PCS.UpdateJourneyTrail(frame)
    end
    frame.trailLimit=Button(trail,"Limit Trail: On",16,-50,174,function()
        PCS.db.journeyLimitTrail=not PCS.db.journeyLimitTrail;UpdateTrail()
    end)
    frame.trailFade=Button(trail,"Fade Older Trail: On",205,-50,209,function()
        PCS.db.journeyFadeTrail=not PCS.db.journeyFadeTrail;UpdateTrail()
    end)
    Label(trail,"Full-strength distance",11,16,-93,180)
    local function ChangeYards(delta)
        PCS.db.journeyTrailYards=math.max(250,math.min(20000,PCS.db.journeyTrailYards+delta))
        UpdateTrail()
    end
    Button(trail,"-",205,-88,36,function() ChangeYards(-250) end)
    frame.trailYards=Label(trail,"",13,254,-93,113)
    Button(trail,"+",378,-88,36,function() ChangeYards(250) end)
    frame.trailKeep=Button(trail,"Keep Thin Trail: Off",16,-122,205,function()
        PCS.db.journeyKeepThinTrail=not PCS.db.journeyKeepThinTrail;UpdateTrail()
    end)
    Label(trail,"Keep Thin Trail retains the older route when Limit Trail is on.",11,16,-157,397)
    Label(trail,"With the limit off, the route uses the full stroke.",11,16,-178,397)
    Label(trail,"With both fading and Keep Thin Trail off, older sections are hidden.",11,16,-199,397)

    local pinsTitle=PCS.UIFont(pins,"JOURNEY MAP PINS",15);pinsTitle:SetPoint("TOPLEFT",pins,"TOPLEFT",46,-15);pinsTitle:SetWidth(350)
    Button(pins,"Back",462,-12,64,function() pins:Hide();main:Show() end)
    Label(pins,"Leave selected event icons on the map after they play.",11,16,-47,508)
    Label(pins,"Visible events still animate. Pins require a recorded route position.",11,16,-65,508)
    frame.pinChoices={}
    for kind,def in ipairs(PCS.levelMilestoneTypes) do
        local k=kind
        local choice=Button(pins,def.label,16,-93,166,function()
            local map=PCS.db.journeyLeavePins
            map[def.key]=not map[def.key] or nil
            PCS.UpdateJourneySettings(frame)
            if not PCS.JourneyEventAnimated(k) and not PCS.JourneyEventOnTimeline(k) then
                rebuild(true)
            end
            PCS.InvalidateJourneyPins(frame)
            PCS.UpdateJourneyPins(frame)
        end)
        frame.pinChoices[def.key]=choice
    end
    LayoutPinChoices(frame)

    local function MakeEditBox(parent, x, y, w, h, numeric, onChanged)
        local wrap = CreateFrame("Frame", nil, parent)
        wrap:SetSize(w, h)
        wrap:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        PCS.UI.Fill(wrap, "BACKGROUND", C.chrome):SetAllPoints()
        local bdr = PCS.UI.Border(wrap, C.border, 1, "BORDER", 0)
        local edit = CreateFrame("EditBox", nil, wrap)
        edit:SetPoint("TOPLEFT", wrap, "TOPLEFT", 6, -2)
        edit:SetPoint("BOTTOMRIGHT", wrap, "BOTTOMRIGHT", -6, 2)
        edit:SetFont(FONT_PATH, 10.5, "")
        edit:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
        if edit.SetAutoFocus then edit:SetAutoFocus(false) end
        if edit.SetTextInsets then edit:SetTextInsets(0, 0, 0, 0) end
        if numeric and edit.SetNumeric then edit:SetNumeric(true) end
        if edit.SetMaxLetters then edit:SetMaxLetters(numeric and 10 or 48) end
        edit:SetText("")
        edit:SetScript("OnEditFocusGained", function() bdr:SetColor(C.accent) end)
        edit:SetScript("OnEditFocusLost", function() bdr:SetColor(C.border) end)
        edit:SetScript("OnEscapePressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
        edit:SetScript("OnEnterPressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
        if onChanged then
            edit:SetScript("OnTextChanged", function(self)
                local txt = (self.GetText and self:GetText()) or ""
                onChanged(txt)
            end)
        end
        PCS.UI.OnTheme(function() bdr:SetColor(C.border) end)
        return edit, wrap
    end

    local function SmallBtn(parent, text, x, y, w, h, action)
        local b = PCS.UIButton(parent, text, w, action)
        b:SetHeight(h or 20)
        b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        return b
    end

    -- JOURNEY EVENTS & TIMELINE sub-panel (580 x 520): per-event Animated popup & Timeline Bar toggles + Level/Room ticks.
    local EVENTS_PER_PAGE = 12
    local eventsState = { query = "", offset = 0 }
    frame.eventsState = eventsState

    local evPanelTitle = PCS.UIFont(events, "JOURNEY EVENTS & TIMELINE", 15)
    evPanelTitle:SetPoint("TOPLEFT", events, "TOPLEFT", 46, -15)
    evPanelTitle:SetWidth(340)
    SmallBtn(events, "Back", 448, -12, 56, 23, function() events:Hide(); main:Show() end)
    SmallBtn(events, "Close", 510, -12, 54, 23, function() events:Hide() end):SetUIStyle("close")

    local extras = CreateFrame("Frame", nil, events)
    extras:SetSize(548, 32)
    extras:SetPoint("TOPLEFT", events, "TOPLEFT", 16, -46)
    PCS.UI.Fill(extras, "BACKGROUND", C.well):SetAllPoints()
    PCS.UI.Border(extras, C.hairline, 1, "BORDER", 0)
    Label(extras, "TIMELINE:", 9.5, 8, -10, 64)
    frame.levelTicksToggle = SmallBtn(extras, "Level Ticks: On", 74, -5, 118, 22, function()
        PCS.db.journeyLevelTicks = not PCS.db.journeyLevelTicks
        PCS.UpdateJourneySettings(frame)
        frame.refreshLevelTicks()
    end)
    frame.roomTicksToggle = SmallBtn(extras, "Room Ticks: On", 198, -5, 118, 22, function()
        PCS.db.journeyRoomTicks = not PCS.db.journeyRoomTicks
        PCS.UpdateJourneySettings(frame)
        if frame.refreshTimelineTicks then frame.refreshTimelineTicks() end
    end)
    frame.eventsSummaryCount = Label(extras, "", 10, 322, -10, 218)
    frame.eventsSummaryCount:SetJustifyH("RIGHT")

    local function FilteredEvents()
        local q = (eventsState.query or ""):lower()
        local out = {}
        for _, kind in ipairs(OrderedMilestoneKinds()) do
            local def = PCS.levelMilestoneTypes[kind]
            if def and (q == "" or def.label:lower():find(q, 1, true) or def.key:lower():find(q, 1, true)) then
                out[#out + 1] = { kind = kind, def = def }
            end
        end
        return out
    end

    frame.eventsFilter = MakeEditBox(events, 16, -86, 222, 22, false, function(txt)
        eventsState.query = txt:gsub("^%s+", ""):gsub("%s+$", "")
        eventsState.offset = 0
        PCS.RefreshJourneyEventsPanel(frame)
    end)
    SmallBtn(events, "x", 242, -86, 20, 22, function()
        frame.eventsFilter:SetText("")
        eventsState.query = ""
        eventsState.offset = 0
        PCS.RefreshJourneyEventsPanel(frame)
    end)
    local function BulkSet(which, flag)
        for _, item in ipairs(FilteredEvents()) do
            if which == "anim" then PCS.SetJourneyEventAnimated(item.def.key, flag)
            else PCS.SetJourneyEventOnTimeline(item.def.key, flag) end
        end
        PCS.RefreshJourneyEventsPanel(frame)
        rebuild(true)
    end
    frame.eventsAnimAll = SmallBtn(events, "Anim: All", 274, -86, 68, 22, function() BulkSet("anim", true) end)
    frame.eventsAnimOff = SmallBtn(events, "Anim: Off", 346, -86, 68, 22, function() BulkSet("anim", false) end)
    frame.eventsBarAll = SmallBtn(events, "Bar: All", 424, -86, 66, 22, function() BulkSet("bar", true) end)
    frame.eventsBarOff = SmallBtn(events, "Bar: Off", 494, -86, 70, 22, function() BulkSet("bar", false) end)

    Label(events, "EVENT", 9.5, 24, -114, 260)
    local animHdr = Label(events, "ANIMATED", 9.5, 368, -114, 88); animHdr:SetJustifyH("CENTER")
    local barHdr = Label(events, "TIMELINE BAR", 9.5, 466, -114, 88); barHdr:SetJustifyH("CENTER")
    local evRule = PCS.UI.Fill(events, "BORDER", C.hairline)
    evRule:SetPoint("TOPLEFT", events, "TOPLEFT", 16, -130)
    evRule:SetSize(548, 1)

    frame.eventFilterRows = {}
    for i = 1, EVENTS_PER_PAGE do
        local row = CreateFrame("Frame", nil, events)
        row:SetSize(548, 25)
        row:SetPoint("TOPLEFT", events, "TOPLEFT", 16, -134 - (i - 1) * 27)
        row.bg = PCS.UI.Fill(row, "BACKGROUND", i % 2 == 0 and C.card or C.surface); row.bg:SetAllPoints()
        row.rule = PCS.UI.Fill(row, "BORDER", C.hairline)
        row.rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
        row.rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
        row.rule:SetHeight(1)
        row.swatch = PCS.UI.Fill(row, "ARTWORK", C.accent, 2)
        row.swatch:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        row.swatch:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        row.swatch:SetWidth(3)
        row.name = PCS.UIFont(row, "", 10.5)
        row.name:SetPoint("LEFT", row, "LEFT", 12, 0); row.name:SetWidth(326); row.name:SetJustifyH("LEFT")
        row.animBtn = SmallBtn(row, "On", 352, -2, 88, 20, function()
            if not row.eventKey then return end
            PCS.SetJourneyEventAnimated(row.eventKey, not PCS.JourneyEventAnimated(row.eventKind))
            PCS.RefreshJourneyEventsPanel(frame)
            rebuild(true)
        end)
        row.tickBtn = SmallBtn(row, "On", 450, -2, 88, 20, function()
            if not row.eventKey then return end
            PCS.SetJourneyEventOnTimeline(row.eventKey, not PCS.JourneyEventOnTimeline(row.eventKind))
            PCS.RefreshJourneyEventsPanel(frame)
            rebuild(true)
        end)
        frame.eventFilterRows[i] = row
    end

    frame.eventsPrev = SmallBtn(events, "<", 16, -464, 28, 22, function()
        eventsState.offset = math.max(0, eventsState.offset - EVENTS_PER_PAGE)
        PCS.RefreshJourneyEventsPanel(frame)
    end)
    frame.eventsPageText = Label(events, "1-12 of " .. #PCS.levelMilestoneTypes, 10, 52, -469, 476)
    frame.eventsPageText:SetJustifyH("CENTER")
    frame.eventsNext = SmallBtn(events, ">", 536, -464, 28, 22, function()
        eventsState.offset = eventsState.offset + EVENTS_PER_PAGE
        PCS.RefreshJourneyEventsPanel(frame)
    end)
    events:SetScript("OnMouseWheel", function(_, delta)
        eventsState.offset = math.max(0, eventsState.offset - (delta > 0 and 2 or -2))
        PCS.RefreshJourneyEventsPanel(frame)
    end)
    Label(events, "Animated: floating map popups during playback.  Timeline Bar: colored ticks on scrubber.", 10, 16, -494, 548)

    -- JOURNEY SOUND EFFECTS sub-panel (776 x 486): per-event assignment, volume slider, unassign & searchable library.
    local EVENT_ROWS = 9
    local LIB_ROWS = 10
    local firstOrdered = OrderedMilestoneKinds()[1]
    local firstDef = (firstOrdered and PCS.levelMilestoneTypes[firstOrdered]) or PCS.levelMilestoneTypes[1]
    local soundState = {
        selectedKey = firstDef and firstDef.key or "death",
        eventQuery = "",
        eventOffset = 0,
        libQuery = "",
        libOffset = 0,
    }
    frame.soundState = soundState

    local soundsTitle = PCS.UIFont(sounds, "JOURNEY SOUND EFFECTS", 15)
    soundsTitle:SetPoint("TOPLEFT", sounds, "TOPLEFT", 46, -15)
    soundsTitle:SetWidth(192)
    frame.soundAssignedCount = Label(sounds, "0 / " .. #PCS.levelMilestoneTypes .. " assigned", 11, 242, -16, 112)
    frame.soundChannelBtn = SmallBtn(sounds, "Channel: Master", 360, -12, 120, 23, function()
        PCS.CycleJourneySoundChannel()
        PCS.RefreshJourneySoundPanel(frame)
    end)
    frame.soundDefaultsBtn = SmallBtn(sounds, "Defaults", 486, -12, 74, 23, function()
        PCS.StopJourneyPreviewSound()
        PCS.ResetJourneyEventSoundsToDefaults()
        PCS.RefreshJourneySoundPanel(frame)
    end)
    frame.soundClearAllBtn = SmallBtn(sounds, "Clear All", 566, -12, 76, 23, function()
        PCS.StopJourneyPreviewSound()
        PCS.ClearAllJourneyEventSounds()
        PCS.RefreshJourneySoundPanel(frame)
    end)
    SmallBtn(sounds, "Back", 648, -12, 52, 23, function()
        PCS.StopJourneyPreviewSound()
        sounds:Hide(); main:Show()
    end)
    SmallBtn(sounds, "Close", 706, -12, 56, 23, function()
        PCS.StopJourneyPreviewSound()
        sounds:Hide()
    end):SetUIStyle("close")

    -- LEFT COLUMN: Journey Events List + Selected Event Volume & Mute Inspector
    local leftCol = CreateFrame("Frame", nil, sounds)
    leftCol:SetSize(362, 426)
    leftCol:SetPoint("TOPLEFT", sounds, "TOPLEFT", 14, -48)
    PCS.UI.Fill(leftCol, "BACKGROUND", C.well):SetAllPoints()
    PCS.UI.Border(leftCol, C.hairline, 1, "BORDER", 0)
    leftCol:EnableMouseWheel(true)

    local evHeader = PCS.UIFont(leftCol, "JOURNEY EVENTS (" .. #PCS.levelMilestoneTypes .. ")", 11)
    evHeader:SetPoint("TOPLEFT", leftCol, "TOPLEFT", 10, -8); evHeader:SetWidth(185)
    evHeader:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
    Label(leftCol, "Playback only (muted on scrub)", 9.5, 195, -9, 158)

    frame.soundEventFilter = MakeEditBox(leftCol, 8, -26, 322, 22, false, function(txt)
        soundState.eventQuery = txt:gsub("^%s+", ""):gsub("%s+$", "")
        soundState.eventOffset = 0
        PCS.RefreshJourneySoundPanel(frame)
    end)
    SmallBtn(leftCol, "x", 334, -26, 20, 22, function()
        frame.soundEventFilter:SetText("")
        soundState.eventQuery = ""
        soundState.eventOffset = 0
        PCS.RefreshJourneySoundPanel(frame)
    end)

    frame.soundEventRows = {}
    for i = 1, EVENT_ROWS do
        local row = CreateFrame("Button", nil, leftCol)
        row:SetSize(346, 28)
        row:SetPoint("TOPLEFT", leftCol, "TOPLEFT", 8, -54 - (i - 1) * 31)
        row.bg = PCS.UI.Fill(row, "BACKGROUND", C.card); row.bg:SetAllPoints()
        row.bdr = PCS.UI.Border(row, C.hairline, 1, "BORDER", 0)
        row.swatch = PCS.UI.Fill(row, "ARTWORK", C.accent, 2)
        row.swatch:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        row.swatch:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        row.swatch:SetWidth(3)
        row.name = PCS.UIFont(row, "", 10.5)
        row.name:SetPoint("LEFT", row, "LEFT", 9, 0); row.name:SetWidth(144); row.name:SetJustifyH("LEFT")
        row.summary = PCS.UIFont(row, "", 9.5)
        row.summary:SetPoint("LEFT", row, "LEFT", 155, 0); row.summary:SetWidth(134); row.summary:SetJustifyH("RIGHT")
        row.playBtn = SmallBtn(row, ">", 294, -4, 22, 20, function()
            if row.eventKey and PCS.db and PCS.db.journeyEventSounds then
                local cfg = PCS.db.journeyEventSounds[row.eventKey]
                if cfg then PCS.PlayJourneySound(cfg.id, cfg.volume, nil, true) end
            end
        end)
        row.clearBtn = SmallBtn(row, "x", 320, -4, 20, 20, function()
            if row.eventKey then
                PCS.ClearJourneyEventSound(row.eventKey)
                PCS.RefreshJourneySoundPanel(frame)
            end
        end)
        row:SetScript("OnClick", function()
            if row.eventKey then
                soundState.selectedKey = row.eventKey
                PCS.RefreshJourneySoundPanel(frame)
            end
        end)
        row:SetScript("OnEnter", function(self) self._hovered = true; PCS.RefreshJourneySoundPanel(frame) end)
        row:SetScript("OnLeave", function(self) self._hovered = false; PCS.RefreshJourneySoundPanel(frame) end)
        frame.soundEventRows[i] = row
    end

    frame.soundEventPrev = SmallBtn(leftCol, "<", 8, -335, 26, 22, function()
        soundState.eventOffset = math.max(0, soundState.eventOffset - EVENT_ROWS)
        PCS.RefreshJourneySoundPanel(frame)
    end)
    frame.soundEventPageText = Label(leftCol, "1-9 of " .. #PCS.levelMilestoneTypes, 10, 42, -340, 278)
    frame.soundEventPageText:SetJustifyH("CENTER")
    frame.soundEventNext = SmallBtn(leftCol, ">", 328, -335, 26, 22, function()
        soundState.eventOffset = soundState.eventOffset + EVENT_ROWS
        PCS.RefreshJourneySoundPanel(frame)
    end)
    leftCol:SetScript("OnMouseWheel", function(_, delta)
        soundState.eventOffset = math.max(0, soundState.eventOffset - (delta > 0 and 2 or -2))
        PCS.RefreshJourneySoundPanel(frame)
    end)

    -- Selected Event Inspector (Test, Unassign, Procedural Volume Slider 0%-100%)
    local insp = CreateFrame("Frame", nil, leftCol)
    insp:SetSize(346, 56)
    insp:SetPoint("TOPLEFT", leftCol, "TOPLEFT", 8, -363)
    PCS.UI.Fill(insp, "BACKGROUND", C.card):SetAllPoints()
    PCS.UI.Border(insp, C.border, 1, "BORDER", 0)

    frame.soundSelectedLabel = PCS.UIFont(insp, "", 10.5)
    frame.soundSelectedLabel:SetPoint("TOPLEFT", insp, "TOPLEFT", 8, -7)
    frame.soundSelectedLabel:SetWidth(214); frame.soundSelectedLabel:SetJustifyH("LEFT")
    frame.soundSelectedLabel:SetTextColor(C.text[1], C.text[2], C.text[3], 1)

    frame.soundTestBtn = SmallBtn(insp, "Test", 226, -5, 46, 20, function()
        local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
        if cfg then PCS.PlayJourneySound(cfg.id, cfg.volume, nil, true) end
    end)
    frame.soundUnassignBtn = SmallBtn(insp, "Unassign", 276, -5, 64, 20, function()
        PCS.StopJourneyPreviewSound()
        PCS.ClearJourneyEventSound(soundState.selectedKey)
        PCS.RefreshJourneySoundPanel(frame)
    end)

    Label(insp, "Vol", 10, 8, -34, 26)
    local function NudgeVol(delta)
        local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
        if not cfg then return end
        PCS.SetJourneyEventSoundVolume(soundState.selectedKey, (cfg.volume or 1) + delta)
        PCS.RefreshJourneySoundPanel(frame)
        if cfg.volume > 0 then PCS.PlayJourneySound(cfg.id, cfg.volume, nil, true) end
    end
    frame.soundVolDown = SmallBtn(insp, "-", 36, -31, 22, 18, function() NudgeVol(-0.05) end)

    local volSlider = CreateFrame("Button", nil, insp)
    volSlider:SetSize(206, 18)
    volSlider:SetPoint("TOPLEFT", insp, "TOPLEFT", 62, -31)
    volSlider:EnableMouse(true)
    volSlider:EnableMouseWheel(true)
    local volTrack = PCS.UI.Fill(volSlider, "BACKGROUND", C.well)
    volTrack:SetPoint("LEFT", volSlider, "LEFT", 0, 0); volTrack:SetPoint("RIGHT", volSlider, "RIGHT", 0, 0); volTrack:SetHeight(5)
    local volBorder = PCS.UI.Border(volSlider, C.hairline, 1, "BORDER", 0)
    volSlider.fill = PCS.UI.Fill(volSlider, "ARTWORK", C.accent)
    volSlider.fill:SetPoint("LEFT", volSlider, "LEFT", 1, 0); volSlider.fill:SetHeight(4)
    volSlider.thumb = PCS.UI.Fill(volSlider, "OVERLAY", C.accentBright)
    volSlider.thumb:SetSize(8, 14)
    volSlider.thumb:SetPoint("LEFT", volSlider, "LEFT", 0, 0)
    PCS.UI.OnTheme(function()
        volSlider.fill:SetColorTexture(unpack(C.accent))
        volSlider.thumb:SetColorTexture(unpack(C.accentBright))
        volBorder:SetColor(C.hairline)
    end)
    local function SetVolFromCursor(self)
        local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
        if not cfg then return end
        local cx = PCS.Read(GetCursorPosition)
        local scale = (self.GetEffectiveScale and PCS.Read(self.GetEffectiveScale, self)) or 1
        local left = self.GetLeft and PCS.Read(self.GetLeft, self)
        local width = self:GetWidth() or 206
        if not (PCS.Number(cx) and PCS.Number(left) and width > 0) then return end
        local frac = math.max(0, math.min(1, ((cx / scale) - left) / width))
        PCS.SetJourneyEventSoundVolume(soundState.selectedKey, frac)
        PCS.RefreshJourneySoundPanel(frame)
    end
    volSlider:SetScript("OnMouseDown", function(self)
        local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
        if not cfg then return end
        self._dragging = true
        SetVolFromCursor(self)
        self:SetScript("OnUpdate", SetVolFromCursor)
    end)
    volSlider:SetScript("OnMouseUp", function(self)
        if not self._dragging then return end
        self._dragging = nil
        self:SetScript("OnUpdate", nil)
        SetVolFromCursor(self)
        local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
        if cfg and cfg.volume > 0 then PCS.PlayJourneySound(cfg.id, cfg.volume, nil, true) end
    end)
    volSlider:SetScript("OnHide", function(self)
        self._dragging = nil
        self:SetScript("OnUpdate", nil)
    end)
    volSlider:SetScript("OnMouseWheel", function(_, delta) NudgeVol(delta > 0 and 0.05 or -0.05) end)
    frame.soundVolSlider = volSlider

    frame.soundVolUp = SmallBtn(insp, "+", 272, -31, 22, 18, function() NudgeVol(0.05) end)
    frame.soundVolText = Label(insp, "--", 10, 298, -34, 42)
    frame.soundVolText:SetJustifyH("RIGHT")

    -- RIGHT COLUMN: Searchable Client Sound Library + Custom SoundKit ID
    local rightCol = CreateFrame("Frame", nil, sounds)
    rightCol:SetSize(376, 426)
    rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 10, 0)
    PCS.UI.Fill(rightCol, "BACKGROUND", C.well):SetAllPoints()
    PCS.UI.Border(rightCol, C.hairline, 1, "BORDER", 0)
    rightCol:EnableMouseWheel(true)

    local libHeader = PCS.UIFont(rightCol, "SOUND LIBRARY", 11)
    libHeader:SetPoint("TOPLEFT", rightCol, "TOPLEFT", 10, -8); libHeader:SetWidth(140)
    libHeader:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
    frame.soundLibCount = Label(rightCol, "", 9.5, 154, -9, 212)
    frame.soundLibCount:SetJustifyH("RIGHT")

    frame.soundLibSearch = MakeEditBox(rightCol, 8, -26, 336, 22, false, function(txt)
        soundState.libQuery = txt:gsub("^%s+", ""):gsub("%s+$", "")
        soundState.libOffset = 0
        PCS.RefreshJourneySoundPanel(frame)
    end)
    SmallBtn(rightCol, "x", 348, -26, 20, 22, function()
        frame.soundLibSearch:SetText("")
        soundState.libQuery = ""
        soundState.libOffset = 0
        PCS.RefreshJourneySoundPanel(frame)
    end)

    frame.soundLibRows = {}
    for i = 1, LIB_ROWS do
        local row = CreateFrame("Button", nil, rightCol)
        row:SetSize(360, 28)
        row:SetPoint("TOPLEFT", rightCol, "TOPLEFT", 8, -54 - (i - 1) * 31)
        row.bg = PCS.UI.Fill(row, "BACKGROUND", C.card); row.bg:SetAllPoints()
        row.bdr = PCS.UI.Border(row, C.hairline, 1, "BORDER", 0)
        row.accent = PCS.UI.Fill(row, "ARTWORK", C.accent, 2)
        row.accent:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        row.accent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        row.accent:SetWidth(2); row.accent:Hide()
        row.name = PCS.UIFont(row, "", 10)
        row.name:SetPoint("LEFT", row, "LEFT", 8, 0); row.name:SetWidth(206); row.name:SetJustifyH("LEFT")
        row.idText = PCS.UIFont(row, "", 9.5)
        row.idText:SetPoint("LEFT", row, "LEFT", 216, 0); row.idText:SetWidth(58); row.idText:SetJustifyH("RIGHT")
        row.idText:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
        row.playBtn = SmallBtn(row, ">", 278, -4, 24, 20, function()
            if row.soundEntry then
                local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
                local vol = (cfg and cfg.volume and cfg.volume > 0) and cfg.volume or 1
                PCS.PlayJourneySound(row.soundEntry.id, vol, nil, true)
            end
        end)
        row.assignBtn = SmallBtn(row, "Set", 306, -4, 48, 20, function()
            if row.soundEntry and soundState.selectedKey then
                PCS.SetJourneyEventSound(soundState.selectedKey, row.soundEntry.id, row.soundEntry.name)
                local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
                PCS.PlayJourneySound(row.soundEntry.id, (cfg and cfg.volume and cfg.volume > 0) and cfg.volume or 1, nil, true)
                PCS.RefreshJourneySoundPanel(frame)
            end
        end)
        row:SetScript("OnClick", function()
            if row.soundEntry then
                local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
                local vol = (cfg and cfg.volume and cfg.volume > 0) and cfg.volume or 1
                PCS.PlayJourneySound(row.soundEntry.id, vol, nil, true)
            end
        end)
        frame.soundLibRows[i] = row
    end

    frame.soundLibPrev = SmallBtn(rightCol, "<", 8, -365, 26, 22, function()
        soundState.libOffset = math.max(0, soundState.libOffset - LIB_ROWS)
        PCS.RefreshJourneySoundPanel(frame)
    end)
    frame.soundLibPageText = Label(rightCol, "Page 1 / 1", 10, 42, -370, 292)
    frame.soundLibPageText:SetJustifyH("CENTER")
    frame.soundLibNext = SmallBtn(rightCol, ">", 342, -365, 26, 22, function()
        soundState.libOffset = soundState.libOffset + LIB_ROWS
        PCS.RefreshJourneySoundPanel(frame)
    end)
    rightCol:SetScript("OnMouseWheel", function(_, delta)
        soundState.libOffset = math.max(0, soundState.libOffset - (delta > 0 and 3 or -3))
        PCS.RefreshJourneySoundPanel(frame)
    end)

    -- Custom SoundKit ID input bar
    Label(rightCol, "Custom ID:", 10, 10, -400, 64)
    frame.soundCustomID = MakeEditBox(rightCol, 76, -395, 134, 22, true)
    frame.soundCustomTest = SmallBtn(rightCol, "Test", 216, -395, 64, 22, function()
        local id = tonumber((frame.soundCustomID.GetText and frame.soundCustomID:GetText()) or "")
        if PCS.Number(id) and id > 0 then
            local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
            PCS.PlayJourneySound(math.floor(id), (cfg and cfg.volume and cfg.volume > 0) and cfg.volume or 1, nil, true)
        end
    end)
    frame.soundCustomAssign = SmallBtn(rightCol, "Assign", 286, -395, 82, 22, function()
        local id = tonumber((frame.soundCustomID.GetText and frame.soundCustomID:GetText()) or "")
        if PCS.Number(id) and id > 0 and soundState.selectedKey then
            id = math.floor(id)
            PCS.SetJourneyEventSound(soundState.selectedKey, id, "SoundKit #" .. id)
            local cfg = PCS.db and PCS.db.journeyEventSounds and PCS.db.journeyEventSounds[soundState.selectedKey]
            PCS.PlayJourneySound(id, (cfg and cfg.volume and cfg.volume > 0) and cfg.volume or 1, nil, true)
            PCS.RefreshJourneySoundPanel(frame)
        end
    end)

    PCS.UI.OnTheme(function()
        if frame.soundsPanel and frame.soundsPanel:IsShown() then
            PCS.RefreshJourneySoundPanel(frame)
        end
        if frame.eventsPanel and frame.eventsPanel:IsShown() then
            PCS.RefreshJourneyEventsPanel(frame)
        end
    end)

    PCS.UpdateJourneySettings(frame)
end

function PCS.RefreshJourneyEventsPanel(frame)
    if not (frame and frame.eventsPanel and PCS.db) then return end
    local st = frame.eventsState or { query = "", offset = 0 }
    local total = #PCS.levelMilestoneTypes
    local animOn, barOn = 0, 0
    for kind = 1, total do
        if PCS.JourneyEventAnimated(kind) then animOn = animOn + 1 end
        if PCS.JourneyEventOnTimeline(kind) then barOn = barOn + 1 end
    end
    PCS.PutUI(frame.eventsSummaryCount, animOn .. "/" .. total .. " Anim  ·  " .. barOn .. "/" .. total .. " Bar")
    PCS.PutUI(frame.levelTicksToggle.label, PCS.db.journeyLevelTicks and "Level Ticks: On" or "Level Ticks: Off")
    PCS.HighlightTrackerButton(frame.levelTicksToggle, PCS.db.journeyLevelTicks == true)
    PCS.PutUI(frame.roomTicksToggle.label, PCS.db.journeyRoomTicks ~= false and "Room Ticks: On" or "Room Ticks: Off")
    PCS.HighlightTrackerButton(frame.roomTicksToggle, PCS.db.journeyRoomTicks ~= false)

    local q = (st.query or ""):lower()
    local list = {}
    for _, kind in ipairs(OrderedMilestoneKinds()) do
        local def = PCS.levelMilestoneTypes[kind]
        if def and (q == "" or def.label:lower():find(q, 1, true) or def.key:lower():find(q, 1, true)) then
            list[#list + 1] = { kind = kind, def = def }
        end
    end
    local rows = frame.eventFilterRows or {}
    local maxOffset = math.max(0, #list - #rows)
    st.offset = math.max(0, math.min(st.offset or 0, maxOffset))
    for i, row in ipairs(rows) do
        local item = list[st.offset + i]
        row.eventKind = item and item.kind or nil
        row.eventKey = item and item.def.key or nil
        row:SetShown(item ~= nil)
        if item then
            local def = item.def
            local a = PCS.JourneyEventAnimated(item.kind)
            local t = PCS.JourneyEventOnTimeline(item.kind)
            row.swatch:SetColorTexture(def.color[1], def.color[2], def.color[3], 1)
            row.name:SetTextColor(def.color[1], def.color[2], def.color[3], 1)
            PCS.PutUI(row.name, def.label)
            PCS.PutUI(row.animBtn.label, a and "On" or "Off")
            PCS.HighlightTrackerButton(row.animBtn, a)
            PCS.PutUI(row.tickBtn.label, t and "On" or "Off")
            PCS.HighlightTrackerButton(row.tickBtn, t)
        end
    end
    local fromIdx = #list > 0 and (st.offset + 1) or 0
    local toIdx = math.min(#list, st.offset + #rows)
    PCS.PutUI(frame.eventsPageText, fromIdx .. "-" .. toIdx .. " of " .. #list)
    frame.eventsPrev:SetEnabled(st.offset > 0)
    frame.eventsNext:SetEnabled(st.offset < maxOffset)
end

function PCS.RefreshJourneySoundPanel(frame)
    if not (frame and frame.soundsPanel and PCS.db) then return end
    local sounds = PCS.db.journeyEventSounds or {}
    local st = frame.soundState
    local totalTypes = #PCS.levelMilestoneTypes
    local assignedCount = 0
    for _, def in ipairs(PCS.levelMilestoneTypes) do
        if sounds[def.key] then assignedCount = assignedCount + 1 end
    end
    PCS.PutUI(frame.soundAssignedCount, assignedCount .. " / " .. totalTypes .. " assigned")
    PCS.PutUI(frame.soundChannelBtn.label, "Channel: " .. (PCS.db.journeySoundChannel or "Master"))
    frame.soundClearAllBtn:SetEnabled(assignedCount > 0)

    -- Filter and render Journey Event rows
    local evQ = (st.eventQuery or ""):lower()
    local evList = {}
    for _, kind in ipairs(OrderedMilestoneKinds()) do
        local def = PCS.levelMilestoneTypes[kind]
        if def and (evQ == "" or def.label:lower():find(evQ, 1, true) or def.key:lower():find(evQ, 1, true)) then
            evList[#evList + 1] = def
        end
    end
    local maxEvOffset = math.max(0, #evList - #frame.soundEventRows)
    st.eventOffset = math.max(0, math.min(st.eventOffset or 0, maxEvOffset))
    for i, row in ipairs(frame.soundEventRows) do
        local def = evList[st.eventOffset + i]
        row.eventKey = def and def.key or nil
        row:SetShown(def ~= nil)
        if def then
            local cfg = sounds[def.key]
            local selected = (st.selectedKey == def.key)
            row.swatch:SetColorTexture(def.color[1], def.color[2], def.color[3], 1)
            row.bg:SetColorTexture(unpack(selected and C.accentPill or (row._hovered and C.cardHover or C.card)))
            row.bdr:SetColor(selected and C.accent or C.hairline)
            row.name:SetTextColor(unpack(selected and C.text or C.btnText))
            PCS.PutUI(row.name, def.label)
            if cfg then
                local pct = math.floor((cfg.volume or 1) * 100 + 0.5)
                row.summary:SetTextColor(unpack(pct > 0 and C.accentBright or C.dim))
                local shortName = #cfg.name > 16 and (cfg.name:sub(1, 15) .. "…") or cfg.name
                PCS.PutUI(row.summary, shortName .. " (" .. pct .. "%)")
                row.playBtn:Show()
                row.clearBtn:Show()
            else
                row.summary:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 1)
                PCS.PutUI(row.summary, "Off")
                row.playBtn:Hide()
                row.clearBtn:Hide()
            end
        end
    end
    local evFrom = #evList > 0 and (st.eventOffset + 1) or 0
    local evTo = math.min(#evList, st.eventOffset + #frame.soundEventRows)
    PCS.PutUI(frame.soundEventPageText, evFrom .. "-" .. evTo .. " of " .. #evList)
    frame.soundEventPrev:SetEnabled(st.eventOffset > 0)
    frame.soundEventNext:SetEnabled(st.eventOffset < maxEvOffset)

    -- Selected Event Inspector
    local selDef
    for _, def in ipairs(PCS.levelMilestoneTypes) do
        if def.key == st.selectedKey then selDef = def; break end
    end
    local selCfg = selDef and sounds[selDef.key] or nil
    if selDef then
        local suffix = selCfg and selCfg.name or "Off (Unassigned)"
        PCS.PutUI(frame.soundSelectedLabel, selDef.label .. "  ·  " .. suffix)
    else
        PCS.PutUI(frame.soundSelectedLabel, "Select an event")
    end
    local hasCfg = selCfg ~= nil
    frame.soundTestBtn:SetEnabled(hasCfg and (selCfg.volume or 1) > 0)
    frame.soundUnassignBtn:SetEnabled(hasCfg)
    frame.soundVolDown:SetEnabled(hasCfg and (selCfg.volume or 1) > 0)
    frame.soundVolUp:SetEnabled(hasCfg and (selCfg.volume or 1) < 1)
    local vol = hasCfg and (selCfg.volume or 1) or 0
    local sliderW = frame.soundVolSlider:GetWidth() or 206
    frame.soundVolSlider.fill:SetShown(hasCfg and vol > 0)
    frame.soundVolSlider.fill:SetWidth(math.max(1, (sliderW - 2) * vol))
    frame.soundVolSlider.thumb:SetShown(hasCfg)
    if hasCfg then
        frame.soundVolSlider.thumb:ClearAllPoints()
        frame.soundVolSlider.thumb:SetPoint("LEFT", frame.soundVolSlider, "LEFT", math.floor((sliderW - 8) * vol + 0.5), 0)
        PCS.PutUI(frame.soundVolText, math.floor(vol * 100 + 0.5) .. "%")
    else
        PCS.PutUI(frame.soundVolText, "--")
    end

    -- Searchable Client Sound Library
    local fullLib = PCS.BuildJourneySoundLibrary()
    local matched = PCS.FilterJourneySoundLibrary(st.libQuery)
    if (st.libQuery or "") ~= "" then
        PCS.PutUI(frame.soundLibCount, #matched .. " / " .. #fullLib .. " matching")
    else
        PCS.PutUI(frame.soundLibCount, #fullLib .. " client sounds")
    end
    local pageSize = #frame.soundLibRows
    local maxLibOffset = math.max(0, #matched - pageSize)
    st.libOffset = math.max(0, math.min(st.libOffset or 0, maxLibOffset))
    local totalPages = math.max(1, math.ceil(#matched / pageSize))
    local curPage = math.floor(st.libOffset / pageSize) + 1
    for i, row in ipairs(frame.soundLibRows) do
        local entry = matched[st.libOffset + i]
        row.soundEntry = entry
        row:SetShown(entry ~= nil)
        if entry then
            local used = selCfg ~= nil and selCfg.id == entry.id
            row.bg:SetColorTexture(unpack(used and C.accentPill or C.card))
            row.bdr:SetColor(used and C.accent or C.hairline)
            row.accent:SetShown(used)
            if used then row.accent:SetColorTexture(unpack(C.accent)) end
            row.name:SetTextColor(unpack(used and C.text or C.btnText))
            PCS.PutUI(row.name, entry.name)
            PCS.PutUI(row.idText, "#" .. entry.id)
            PCS.PutUI(row.assignBtn.label, used and "Used" or "Set")
            PCS.HighlightTrackerButton(row.assignBtn, used)
        end
    end
    PCS.PutUI(frame.soundLibPageText, "Page " .. curPage .. " / " .. totalPages)
    frame.soundLibPrev:SetEnabled(st.libOffset > 0)
    frame.soundLibNext:SetEnabled(st.libOffset < maxLibOffset)
end

function PCS.UpdateJourneySettings(frame)
    local db=PCS.db
    PCS.PutUI(frame.mapMode.label,db.journeyReplayZoneView and "Map: Zone" or "Map: World")
    PCS.PutUI(frame.recordStatus,"Location recording: "..(db.journeyReplayRecording and "On" or "Off").."   |   /amxlt record on/off")
    PCS.PutUI(frame.interval,"Sample: "..db.journeyRouteInterval.."s")
    local count,width,threshold=db.journeyMapLayerCount,db.journeyMapBlendWidth,db.journeyTerrainThreshold
    local terrain=count>1 and db.journeyTerrainAlways
    SetArtworkRow(frame.artworkLayerCount,count==1 and "1 (painted only)" or tostring(count),count>1,count<4)
    PCS.PutUI(frame.artworkStages,"World view: "..(terrain and terrainStages or paintedStages)[count])
    SetArtworkRow(frame.artworkBlendWidth,width==0 and "Off (instant)" or width.."% of the zoom range",
        count>1 and width>0,count>1 and width<30)
    local paintedCount,_,zoneThreshold=PCS.JourneyWorldPaintedStages(db)
    local hasZoneTransition=paintedCount>=2
    local zonePercent=math.floor(zoneThreshold*1000+.5)/10
    local zoneText=db.journeyZoneThreshold and "%g%% of zoom" or "%g%% of zoom (default)"
    SetArtworkRow(frame.artworkZoneThreshold,
        hasZoneTransition and zoneText:format(zonePercent) or "Layer unavailable",
        hasZoneTransition and zoneThreshold>.05,hasZoneTransition and zoneThreshold<1)
    frame.artworkZoneDefault:SetEnabled(hasZoneTransition and db.journeyZoneThreshold~=nil)
    PCS.PutUI(frame.terrainToggle.label,terrain and "Close-up Terrain: On" or "Close-up Terrain: Off")
    frame.terrainToggle:SetEnabled(count>1)
    PCS.HighlightTrackerButton(frame.terrainToggle,terrain and count>1)
    PCS.PutUI(frame.terrainHint,count==1 and "Requires at least two zoom layers." or
        (terrain and "Uses terrain where tiles are available." or "Painted artwork at every zoom."))
    SetArtworkRow(frame.artworkTerrainThreshold,threshold.."% of the zoom range",
        terrain and threshold>5,terrain and threshold<100)
    PCS.PutUI(frame.trailLimit.label,db.journeyLimitTrail and "Limit Trail: On" or "Limit Trail: Off")
    PCS.PutUI(frame.trailFade.label,db.journeyFadeTrail and "Fade Older Trail: On" or "Fade Older Trail: Off")
    PCS.PutUI(frame.trailKeep.label,db.journeyKeepThinTrail and "Keep Thin Trail: On" or "Keep Thin Trail: Off")
    PCS.HighlightTrackerButton(frame.trailLimit,db.journeyLimitTrail==true)
    PCS.HighlightTrackerButton(frame.trailFade,db.journeyFadeTrail==true)
    PCS.HighlightTrackerButton(frame.trailKeep,db.journeyKeepThinTrail==true)
    PCS.PutUI(frame.trailYards,PCS.FormatNumber(db.journeyTrailYards).." yd")
    PCS.PutUI(frame.levelTicksToggle.label,db.journeyLevelTicks and "Level Ticks: On" or "Level Ticks: Off")
    PCS.HighlightTrackerButton(frame.levelTicksToggle,db.journeyLevelTicks==true)
    if frame.roomTicksToggle then
        PCS.PutUI(frame.roomTicksToggle.label,db.journeyRoomTicks~=false and "Room Ticks: On" or "Room Ticks: Off")
        PCS.HighlightTrackerButton(frame.roomTicksToggle,db.journeyRoomTicks~=false)
    end
    LayoutPinChoices(frame)
    for _,def in ipairs(PCS.levelMilestoneTypes) do
        PCS.PutUI(frame.pinChoices[def.key].label,(db.journeyLeavePins[def.key] and "On  |  " or "Off  |  ")..def.label)
        PCS.HighlightTrackerButton(frame.pinChoices[def.key],db.journeyLeavePins[def.key]==true)
    end
    if frame.eventsPanel and frame.eventsPanel:IsShown() then
        PCS.RefreshJourneyEventsPanel(frame)
    end
    if frame.soundsPanel and frame.soundsPanel:IsShown() then
        PCS.RefreshJourneySoundPanel(frame)
    end
end

function PCS.ToggleJourneySettings(frame)
    if frame.settingsPanel:IsShown() or (frame.eventsPanel and frame.eventsPanel:IsShown()) or frame.pinsPanel:IsShown() or frame.trailPanel:IsShown() or frame.artworkPanel:IsShown() or (frame.soundsPanel and frame.soundsPanel:IsShown()) then
        PCS.StopJourneyPreviewSound()
        frame.settingsPanel:Hide();frame.pinsPanel:Hide();frame.trailPanel:Hide();frame.artworkPanel:Hide()
        if frame.eventsPanel then frame.eventsPanel:Hide() end
        if frame.soundsPanel then frame.soundsPanel:Hide() end
    else
        PCS.UpdateJourneySettings(frame)
        frame.settingsPanel:Show()
    end
end
