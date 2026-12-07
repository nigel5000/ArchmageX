local _, _AMX = ...; local O = _AMX and _AMX.Module and _AMX.Module("OwnedItems") or _AMX
local LIMIT = 2000000
local meta = { "guid", "name", "realm", "realmKey", "realmID", "region", "mode", "project", "faction",
    "hardcore", "selfFound", "dead", "identityAt", "aliases" }
local function Hex(text) return (text:gsub(".", function(c) return string.format("%02x", c:byte()) end)) end
local function Unhex(text)
    if type(text) ~= "string" or #text%2 ~= 0 or text:find("[^%x]") then return nil end
    return (text:gsub("%x%x", function(c) return string.char(tonumber(c,16)) end))
end
local function Keys(map, numeric)
    local keys = {}
    for key in pairs(map) do
        if (numeric and O.Integer(key,1)) or (not numeric and O.Text(key)) then keys[#keys+1] = key end
    end
    table.sort(keys); return keys
end
local function Checksum(text)
    local a,b = 1,0
    for i=1,#text do a=(a+text:byte(i))%65521; b=(b+a)%65521 end
    return tostring(b*65536+a)
end
local function Flag(value) return value and "1" or "0" end
local function N(value) return O.Integer(value,0,100000000000) and value or 0 end
local function SafeText(text, limit)
    return O.Text(text) and #text <= (limit or 256) and not text:find("%c")
end
local function ValidRecord(r)
    return O.Table(r) and SafeText(r.guid,100) and r.guid:match("^Player%-%d+%-%x+$") and
        SafeText(r.name) and SafeText(r.realm) and O.Integer(r.realmID) and O.Integer(r.region,0,20) and
        O.Integer(r.mode,-1) and O.Integer(r.project) and
        (r.faction=="Alliance" or r.faction=="Horde" or r.faction=="Neutral") and
        (r.hardcore=="0" or r.hardcore=="1" or r.hardcore=="?") and
        (r.selfFound=="0" or r.selfFound=="1" or r.selfFound=="?") and
        O.Table(r.inventory) and O.Table(r.bank)
end

function O.ExportSnapshot()
    O.Scan()
    local lines, characters, items = { "OWNEDITEMS|4" },0,0
    for _, guid in ipairs(Keys(O.db.characters)) do
        local r = O.db.characters[guid]
        if ValidRecord(r) then
            local aliases = {}
            for key, value in pairs(O.Table(r.aliases) and r.aliases or {}) do
                if O.Text(key) and value == true then aliases[#aliases+1] = key end
            end
            table.sort(aliases)
            lines[#lines+1] = table.concat({ "C", Hex(guid), Hex(r.name), Hex(r.realm), r.realmID, r.region, r.mode,
                r.project, Hex(r.faction), r.hardcore, r.selfFound, Flag(r.dead), N(r.identityAt),
                Flag(r.inventoryKnown), N(r.inventoryAt), N(r.inventoryRevision), r.bankNeedsRefresh and "2" or Flag(r.bankKnown), N(r.bankAt),
                N(r.bankRevision), N(r.bankTabs), Hex(table.concat(aliases,",")) }, "|")
            characters = characters + 1
            if O.MoneyKnown(r) then
                lines[#lines+1]=table.concat({"M",Hex(guid),string.format("%.0f",r.money),
                    N(r.moneyAt),N(r.moneyRevision),Flag(r.moneyNeedsRefresh)},"|")
            end
            if r.profileKnown and O.Table(r.profile) then
                local p=O.CharacterInfo(r)
                if p.level~=nil or p.played~=nil then
                    lines[#lines+1]=table.concat({"P",Hex(guid),p.level or 0,
                        p.level==nil and "0" or (p.levelNeedsScan and "2" or "1"),p.played or 0,
                        p.played==nil and "0" or (p.playedNeedsScan and "2" or "1"),N(r.profileAt),N(r.profileRevision)},"|")
                end
            end
            for _, key in ipairs({"inventory","bank"}) do
                for _, id in ipairs(Keys(r[key],true)) do
                    local count = r[key][id]
                    if O.Integer(id,1) and O.Integer(count,1) then
                        local equipped=key=="inventory" and O.Table(r.equipped) and r.equipped[id]==true
                        local bound
                        if key=="inventory" then bound=r.inventoryBound else bound=r.bankBound end
                        local flags=(equipped and 1 or 0)+(O.Table(bound) and bound[id]==true and 2 or 0)
                        lines[#lines+1] = table.concat({ key=="inventory" and "I" or "B", Hex(guid), id, count,flags }, "|")
                        items = items + 1
                    end
                end
            end
        end
    end
    local body = table.concat(lines,"\n") .. "\n"
    local text = body .. "END|" .. characters .. "|" .. items .. "|" .. Checksum(body)
    if #text > LIMIT then return nil, "The export exceeds the supported two-million-character size." end
    return text
end

local function Fields(line)
    local values = {}
    for value in (line .. "|"):gmatch("(.-)|") do values[#values+1] = value end
    return values
end
local function Numeric(value, low, high)
    if type(value) ~= "string" or not value:match("^%-?%d+$") then return nil end
    local number = tonumber(value)
    if O.Integer(number, low or 0, high or 1000000000) then return number end
end
local function Decode(text)
    if not O.Text(text) or #text > LIMIT then return nil, "Paste a complete Owned Items export." end
    text = text:gsub("\r", ""):match("^%s*(.-)%s*$")
    local body, countText, itemsText, checksum = text:match("^(.*\n)END|(%d+)|(%d+)|(%d+)$")
    if not body or Checksum(body) ~= checksum then return nil, "The export is incomplete or its checksum does not match." end
    local records, count, itemCount, first, version = {},0,0,true,nil
    for line in body:gmatch("([^\n]+)\n") do
        if first then
            if line=="OWNEDITEMS|1" then version=1
            elseif line=="OWNEDITEMS|2" then version=2
            elseif line=="OWNEDITEMS|3" then version=3
            elseif line=="OWNEDITEMS|4" then version=4
            else return nil, "Unsupported export version." end
            first = false
        else
            local f = Fields(line)
            if f[1] == "C" and #f == 21 then
                local r = { guid=Unhex(f[2]), name=Unhex(f[3]), realm=Unhex(f[4]), realmID=Numeric(f[5]),
                    region=Numeric(f[6],0,20), mode=Numeric(f[7],-1), project=Numeric(f[8]), faction=Unhex(f[9]),
                    hardcore=f[10], selfFound=f[11], dead=f[12]=="1", identityAt=Numeric(f[13],0,100000000000),
                    inventoryKnown=f[14]=="1", inventoryAt=Numeric(f[15],0,100000000000), inventoryRevision=Numeric(f[16]),
                    bankKnown=f[17]~="0", bankNeedsRefresh=f[17]=="2", bankAt=Numeric(f[18],0,100000000000), bankRevision=Numeric(f[19]),
                    bankTabs=Numeric(f[20],0,50), inventory={}, bank={}, aliases={},moneyKnown=false,
                    equipped={},inventoryBound={},bankBound={} }
                local aliases = Unhex(f[21])
                if not ValidRecord(r) or not r.identityAt or not r.inventoryAt or not r.inventoryRevision or
                    not r.bankAt or not r.bankRevision or not r.bankTabs or aliases==nil or #aliases>20000 or
                    (f[12]~="0" and f[12]~="1") or (f[14]~="0" and f[14]~="1") or
                    (f[17]~="0" and f[17]~="1" and f[17]~="2") or records[r.guid] then return nil, "Invalid character record." end
                r.realmKey = O.RealmKey(r.realm)
                r.aliases[r.realmKey] = true
                for alias in aliases:gmatch("[^,]+") do
                    if not SafeText(alias) then return nil, "Invalid realm list." end
                    r.aliases[O.RealmKey(alias)] = true
                end
                records[r.guid] = r; count = count + 1
                if count>500 then return nil, "Too many character records." end
            elseif version>=2 and f[1]=="M" and #f==6 then
                local guid=Unhex(f[2])
                local record=guid and records[guid]
                local amount=Numeric(f[3],0,O.MAX_MONEY)
                local at,revision=Numeric(f[4],0,100000000000),Numeric(f[5],0,100000000000)
                if not record or record.moneyKnown or not amount or not at or not revision or
                    (f[6]~="0" and f[6]~="1") then return nil,"Invalid or duplicate gold record." end
                record.money,record.moneyKnown,record.moneyAt,record.moneyRevision=amount,true,at,revision
                record.moneyNeedsRefresh=f[6]=="1"
            elseif version>=3 and f[1]=="P" and #f==8 then
                local guid=Unhex(f[2])
                local record=guid and records[guid]
                local level,levelState=Numeric(f[3],0,255),Numeric(f[4],0,2)
                local played,playedState=Numeric(f[5],0,100000000000),Numeric(f[6],0,2)
                local at,revision=Numeric(f[7],0,100000000000),Numeric(f[8],0,100000000000)
                if not record or record.profileKnown or not level or not levelState or not played or not playedState or
                    not at or not revision or (levelState==0 and level~=0) or (levelState~=0 and level==0) or
                    (playedState==0 and played~=0) or (levelState==0 and playedState==0) then
                    return nil,"Invalid or duplicate character profile."
                end
                record.profile={level=levelState~=0 and level or nil,levelNeedsRefresh=levelState~=1,
                    played=playedState~=0 and played or nil,playedKnown=playedState~=0,playedNeedsRefresh=playedState~=1}
                record.profileKnown,record.profileAt,record.profileRevision=true,at,revision
            elseif (f[1]=="I" or f[1]=="B") and ((version<4 and #f==4) or (version==4 and #f==5)) then
                local guid, id, amount = Unhex(f[2]), Numeric(f[3],1), Numeric(f[4],1)
                local r = guid and records[guid]
                local key = f[1]=="I" and "inventory" or "bank"
                local flags=0
                if version==4 then flags=Numeric(f[5],0,3) end
                if not r or not id or not amount or r[key][id] or not r[key.."Known"] or not flags or
                    (key=="bank" and flags%2~=0) then return nil, "Invalid or duplicate item record." end
                r[key][id] = amount; itemCount = itemCount + 1
                if key=="inventory" then
                    if flags%2==1 then r.equipped[id]=true end
                    if flags>=2 then r.inventoryBound[id]=true end
                elseif flags==2 then r.bankBound[id]=true end
                if itemCount>100000 then return nil, "Too many item records." end
            else return nil, "Unrecognized export line." end
        end
    end
    if count ~= tonumber(countText) or itemCount ~= tonumber(itemsText) then return nil, "The export record count does not match." end
    return records
end

local function Newer(incoming, old, key)
    if not incoming[key .. "Known"] then return false end
    local a, b = N(incoming[key .. "At"]), N(old[key .. "At"])
    return not old[key .. "Known"] or a > b or (a==b and N(incoming[key .. "Revision"])>=N(old[key .. "Revision"]))
end
function O.ImportSnapshot(text)
    local records, errorText = Decode(text)
    if not records then return nil, errorText end
    local count, skipped = 0,0
    for guid, incoming in pairs(records) do
        if O.current and guid == O.current.guid then skipped = skipped + 1
        else
            local old = O.db.characters[guid]
            if not ValidRecord(old) then
                incoming.imported = true
                O.db.characters[guid] = incoming
            else
                for _, key in ipairs({"inventory","bank","money","profile"}) do
                    if Newer(incoming, old, key) then
                        if key=="profile" and O.Table(old.profile) then
                            -- A newer partial profile must not erase a known
                            -- level or playtime received in an earlier export.
                            local p,prior=incoming.profile,old.profile
                            if p.level==nil and O.Integer(prior.level,1,255) then p.level=prior.level;p.levelNeedsRefresh=true end
                            if not p.playedKnown and prior.playedKnown and O.Integer(prior.played,0,100000000000) then
                                p.played,p.playedKnown,p.playedNeedsRefresh=prior.played,true,true
                            end
                        end
                        old[key] = incoming[key]
                        old[key.."Known"], old[key.."At"], old[key.."Revision"] = true, incoming[key.."At"], incoming[key.."Revision"]
                        if key=="inventory" then old.equipped,old.inventoryBound=incoming.equipped,incoming.inventoryBound end
                        if key=="bank" then old.bankTabs = incoming.bankTabs;old.bankNeedsRefresh=incoming.bankNeedsRefresh;old.bankBound=incoming.bankBound end
                        if key=="money" then old.moneyNeedsRefresh=incoming.moneyNeedsRefresh end
                    end
                end
                if incoming.identityAt >= N(old.identityAt) then
                    for _, key in ipairs(meta) do old[key] = incoming[key] end
                end
            end
            count = count + 1
        end
    end
    O.Changed(); O.RefreshTooltip()
    return count, skipped
end

local window
local FONT_PATH = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local unpack = unpack or table.unpack
local max, min = math.max, math.min

function O.TransferWindow(mode)
    if not window then
        local UI = O.UI
        local C = UI.C
        local frame = CreateFrame("Frame", "OwnedItemsTransferFrame", UIParent)
        frame:SetPoint("CENTER")
        UI.BuildChrome(frame, "OWNED ITEMS", 740, 480, function() frame:Hide() end)
        frame.drag:SetScript("OnDragStart", function() frame:StartMoving() end)
        frame.drag:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)

        local note = UI.Font(frame, 11, C.muted, "LEFT", true)
        note:SetPoint("TOPLEFT", 18, -54)
        note:SetWidth(704)
        frame.note = note

        local codeWell = CreateFrame("Frame", nil, frame)
        codeWell:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -88)
        codeWell:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 50)
        UI.Level(codeWell, frame, 1)
        codeWell.bg = UI.Fill(codeWell, "BACKGROUND", C.well)
        codeWell.bg:SetAllPoints()
        codeWell.outer = UI.Border(codeWell, C.black, 1, "BORDER", 0)
        codeWell.border = UI.Border(codeWell, C.border, 1, "ARTWORK", 1)
        codeWell:EnableMouse(true)

        local scroll = CreateFrame("ScrollFrame", nil, codeWell)
        scroll:SetPoint("TOPLEFT", codeWell, "TOPLEFT", 6, -6)
        scroll:SetPoint("BOTTOMRIGHT", codeWell, "BOTTOMRIGHT", -18, 6)
        UI.Level(scroll, codeWell, 2)
        if scroll.SetClipsChildren then scroll:SetClipsChildren(true) end
        scroll:EnableMouse(true)

        local codeRange = 0
        local scrollbar = UI.ScrollBar(codeWell, "VERTICAL", 8, 328, function(_, value)
            scroll:SetVerticalScroll(value)
        end)
        scrollbar:SetPoint("TOPRIGHT", codeWell, "TOPRIGHT", -5, -6)
        scrollbar:SetPoint("BOTTOMRIGHT", codeWell, "BOTTOMRIGHT", -5, 6)
        UI.Level(scrollbar, codeWell, 4)

        local edit = CreateFrame("EditBox", nil, scroll)
        UI.Level(edit, scroll, 1)
        edit:SetMultiLine(true)
        edit:SetAutoFocus(false)
        edit:SetMaxLetters(LIMIT)
        edit:SetFont(FONT_PATH, 11.5, "")
        edit:SetTextColor(unpack(C.text))
        edit:SetWidth(676)
        edit:SetHeight(316)
        scroll:SetScrollChild(edit)

        local function PaintCodeWell()
            codeWell.border:SetColor(edit.hasFocus and C.accentBright or C.border)
        end
        UI.OnTheme(PaintCodeWell)

        local function SyncCodeScroll()
            local viewH = O.Call(scroll.GetHeight, scroll) or 328
            local editH = O.Call(edit.GetHeight, edit) or 316
            codeRange = max(0, editH - viewH)
            scrollbar:SetMinMaxValues(0, codeRange)
            scrollbar:SetValue(min(scrollbar:GetValue(), codeRange))
            scrollbar:UpdateThumb(viewH, editH)
            if codeRange > 1 then scrollbar:Show() else scrollbar:Hide() end
        end

        local function Wheel(_, delta)
            scrollbar:SetValue(max(0, min(codeRange, scrollbar:GetValue() - delta * 45)))
        end
        for _, target in ipairs({ codeWell, scroll, scrollbar }) do
            target:EnableMouseWheel(true)
            target:SetScript("OnMouseWheel", Wheel)
        end
        codeWell:SetScript("OnMouseDown", function() edit:SetFocus() end)
        scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)

        edit:SetScript("OnEditFocusGained", function(self) self.hasFocus = true; PaintCodeWell() end)
        edit:SetScript("OnEditFocusLost", function(self) self.hasFocus = false; PaintCodeWell() end)
        edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); frame:Hide() end)
        edit:SetScript("OnTextChanged", function(self)
            local _, lines = self:GetText():gsub("\n", "")
            self:SetHeight(max(316, (lines + 2) * 15))
            SyncCodeScroll()
        end)

        local footer = CreateFrame("Frame", nil, frame)
        footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
        footer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
        footer:SetHeight(42)
        footer.bg = UI.Fill(footer, "BACKGROUND", C.chrome)
        footer.bg:SetAllPoints()
        footer.divider = UI.Fill(footer, "BORDER", C.hairline)
        footer.divider:SetPoint("TOPLEFT", footer, "TOPLEFT", 0, 0)
        footer.divider:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, 0)
        footer.divider:SetHeight(1)

        local statusPip = UI.Fill(footer, "OVERLAY", C.accent)
        statusPip:SetPoint("LEFT", footer, "LEFT", 14, 0)
        statusPip:SetSize(5, 5)
        UI.OnTheme(function() statusPip:SetColorTexture(unpack(C.accent)) end)

        local status = UI.Font(footer, 11, C.muted, "LEFT")
        status:SetPoint("LEFT", statusPip, "RIGHT", 8, 0)
        status:SetPoint("RIGHT", footer, "RIGHT", -248, 0)

        local closeFooter = UI.AlloyButton(footer, "Close", 78, 24, function() frame:Hide() end)
        closeFooter:SetPoint("RIGHT", footer, "RIGHT", -14, 0)
        local selectAll = UI.AlloyButton(footer, "Select All", 92, 24, function()
            edit:SetFocus()
            edit:HighlightText()
        end)
        selectAll:SetPoint("RIGHT", closeFooter, "LEFT", -8, 0)
        local accept = UI.AlloyButton(footer, "Import Snapshot", 136, 24, function()
            local count, extra = O.ImportSnapshot(edit:GetText())
            status:SetText(count and (count .. " character record(s) merged; " .. extra .. " current-character record(s) skipped.") or extra)
        end, "accent")
        accept:SetPoint("RIGHT", closeFooter, "LEFT", -8, 0)

        frame.codeWell, frame.scroll, frame.scrollbar = codeWell, scroll, scrollbar
        frame.edit, frame.status, frame.footer = edit, status, footer
        frame.closeFooter, frame.selectAll, frame.accept = closeFooter, selectAll, accept
        frame.SyncCodeScroll = SyncCodeScroll
        frame:SetScript("OnHide", function() edit:ClearFocus() end)
        window = frame
        if UISpecialFrames then table.insert(UISpecialFrames, "OwnedItemsTransferFrame") end
        if O.SyncTheme then O.SyncTheme() end
    end
    local text, errorText = "", nil
    if mode == "export" then text, errorText = O.ExportSnapshot() end
    window.title:SetText(mode == "export" and "OWNED ITEMS · EXPORT" or "OWNED ITEMS · IMPORT")
    window.note:SetText(mode == "export" and "Click the code well or Select All, press Ctrl+C, then use /oi import on the destination account." or
        "Paste an Owned Items export below. Newer inventory, bank and gold snapshots merge by GUID while preserving your current live character.")
    window.status:SetText(errorText or (mode == "export" and "Snapshot ready to copy." or "Ready to merge pasted character snapshots."))
    window.edit:SetText(text or "")
    if window.SyncCodeScroll then window.SyncCodeScroll() end
    if mode == "export" then
        window.accept:Hide()
        window.selectAll:Show()
    else
        window.selectAll:Hide()
        window.accept:Show()
    end
    window:Show()
    window.edit:SetFocus()
    if mode == "export" then window.edit:HighlightText() end
end
