local ADDON, K = ...
local panel
local page, query = 1, ""
local PAGE_SIZE = 7
local estimates = { "minimum", "midpoint", "maximum" }
local estimateNames = { minimum="Minimum", midpoint="Midpoint", maximum="Maximum" }

local function Label(parent, text, x, y, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

local function Button(parent, text, x, y, width, action)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(width, 23)
    b:SetText(text)
    b:SetScript("OnClick", action)
    return b
end

local function Edit(parent, x, y, width)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", x, y)
    box:SetSize(width, 22)
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return box
end

local function Apply(key, value)
    K.db[key] = value
    if key=="enabled" and value then K.ClearDamageCache() end
    K.RefreshPlates()
    K.RefreshSettings()
end

local function Toggle(key)
    local ok, reason = K.ToggleSpell(key)
    if not ok and reason then panel.note:SetText(reason) end
end

local function ReadColor(spell,key)
    local ready,waiting = K.GetSpellColors(spell)
    return key=="readycolor" and ready or waiting
end

local function ReadV2Color(spell,key)
    local rc,_,wc = K.GetV2SpellStyle(spell)
    return key=="readyColor" and rc or wc
end

local function ReadV2Alpha(spell,key)
    local _,ra,_,wa = K.GetV2SpellStyle(spell)
    return key=="readyAlpha" and ra or wa
end

local function PaintChip(tex,hex,alpha)
    tex:SetColorTexture(tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,alpha or 1)
end

local function OpenColorPicker(initialHex,onPick,box)
    if not ColorPickerFrame and C_AddOns and C_AddOns.LoadAddOn then
        C_AddOns.LoadAddOn("Blizzard_ColorPickerFrame")
    end
    local picker = ColorPickerFrame
    if not picker or not picker.SetupColorPickerAndShow then
        if box then box:SetFocus(); box:HighlightText() end
        return
    end
    picker:SetupColorPickerAndShow({
        r=tonumber(initialHex:sub(1,2),16)/255, g=tonumber(initialHex:sub(3,4),16)/255,
        b=tonumber(initialHex:sub(5,6),16)/255, hasOpacity=false,
        swatchFunc=function()
            local r,g,b = picker:GetColorRGB()
            onPick(string.format("%02X%02X%02X",math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5)))
        end,
        cancelFunc=function() onPick(initialHex) end,
    })
end

local function ChooseColor(slot,key,box)
    local spell,class = slot.key,K.class
    if not spell then return end
    OpenColorPicker(ReadColor(spell,key),function(hex) K.SetSpellColor(class,spell,key,hex) end,box)
end

local function ColorControl(slot,key,title,y)
    local label = Label(panel,title,359,y-4)
    local box = Edit(panel,530,y,64)
    local b = Button(panel,"",489,y,29,function() ChooseColor(slot,key,box) end)
    local chip = b:CreateTexture(nil,"ARTWORK")
    chip:SetPoint("TOPLEFT",5,-5)
    chip:SetPoint("BOTTOMRIGHT",-5,5)
    box:SetMaxLetters(6)
    box:SetScript("OnEditFocusGained",function(self)
        self.spell,self.class = slot.key,K.class
    end)
    box:SetScript("OnEditFocusLost",function(self)
        local hex = self:GetText()
        local spell,class = self.spell,self.class
        self.spell,self.class = nil,nil
        if spell then K.SetSpellColor(class,spell,key,hex) end
        self:SetText(ReadColor(slot.key,key))
    end)
    box:SetScript("OnEscapePressed",function(self)
        self.spell,self.class = nil,nil
        self:ClearFocus()
    end)
    slot[key] = {label=label,button=b,chip=chip,edit=box}
end

local function V2SlotControl(slot,colorKey,alphaKey,title,y)
    local label = Label(panel,title,359,y-4)
    local box = Edit(panel,446,y,60)
    local b = Button(panel,"",414,y,26,function()
        local spell,class = slot.key,K.class
        if not spell then return end
        OpenColorPicker(ReadV2Color(spell,colorKey),function(hex) K.SetV2SpellColor(class,spell,colorKey,hex) end,box)
    end)
    local chip = b:CreateTexture(nil,"ARTWORK")
    chip:SetPoint("TOPLEFT",4,-4)
    chip:SetPoint("BOTTOMRIGHT",-4,4)
    box:SetMaxLetters(6)
    box:SetScript("OnEditFocusGained",function(self) self.spell,self.class = slot.key,K.class end)
    box:SetScript("OnEditFocusLost",function(self)
        local hex,spell,class = self:GetText(),self.spell,self.class
        self.spell,self.class = nil,nil
        if spell then K.SetV2SpellColor(class,spell,colorKey,hex) end
        self:SetText(ReadV2Color(slot.key,colorKey))
    end)
    box:SetScript("OnEscapePressed",function(self) self.spell,self.class = nil,nil; self:ClearFocus() end)
    local function StepAlpha(delta)
        if not slot.key then return end
        local cur = ReadV2Alpha(slot.key,alphaKey)
        K.SetV2SpellAlpha(K.class,slot.key,alphaKey,math.floor((cur+delta)*100+.5)/100)
    end
    local less = Button(panel,"-",514,y,22,function() StepAlpha(-.05) end)
    local value = Label(panel,"",537,y-4)
    value:SetWidth(38); value:SetJustifyH("CENTER")
    local more = Button(panel,"+",576,y,22,function() StepAlpha(.05) end)
    slot[colorKey] = {
        label=label, button=b, chip=chip, edit=box,
        less=less, value=value, more=more,
        SetShown=function(_,shown)
            label:SetShown(shown); b:SetShown(shown); box:SetShown(shown)
            less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
end

local function SetRowShown(group,shown)
    for _,widget in ipairs(group) do if widget and widget.SetShown then widget:SetShown(shown) end end
end

local function Stepper(key, title, y, low, high, step)
    local label = Label(panel,title,337,y-4)
    local function Change(delta)
        local value = math.floor((K.db[key]+delta)*100+.5)/100
        Apply(key,math.max(low,math.min(high,value)))
    end
    local less = Button(panel,"-",484,y,24,function() Change(-step) end)
    local value = Label(panel,"",509,y-4)
    value:SetWidth(58); value:SetJustifyH("CENTER")
    local more = Button(panel,"+",568,y,24,function() Change(step) end)
    panel[key] = {
        label=label,less=less,more=more,value=value,low=low,high=high,
        SetShown=function(_,shown) label:SetShown(shown);less:SetShown(shown);value:SetShown(shown);more:SetShown(shown) end,
    }
end

local function V2Stepper(key, title, y, low, high, step, fmt)
    local label = Label(panel,title,337,y-4)
    local function Change(delta)
        local value = math.floor((K.db.v2[key]+delta)*100+.5)/100
        K.SetV2Option(key,math.max(low,math.min(high,value)))
    end
    local less = Button(panel,"-",514,y,24,function() Change(-step) end)
    local value = Label(panel,"",539,y-4)
    value:SetWidth(54); value:SetJustifyH("CENTER")
    local more = Button(panel,"+",594,y,24,function() Change(step) end)
    local ctl = {
        key=key,label=label,less=less,more=more,value=value,low=low,high=high,fmt=fmt,
        SetShown=function(_,shown) label:SetShown(shown);less:SetShown(shown);value:SetShown(shown);more:SetShown(shown) end,
    }
    panel[key == "scale" and "v2Scale" or key] = ctl
    return ctl
end

local function V2BandRow(toggleKey, colorKey, alphaKey, title, y)
    local check, label
    if toggleKey then
        check = CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate")
        check:SetPoint("TOPLEFT",333,y); check:SetSize(24,24)
        label = Label(panel,title,359,y-5)
        check:SetScript("OnClick",function(self) K.SetV2Option(toggleKey,not not self:GetChecked()) end)
    else
        label = Label(panel,title,337,y-4)
    end
    local box = Edit(panel,478,y,60)
    local b = Button(panel,"",446,y,26,function()
        OpenColorPicker(K.db.v2[colorKey],function(hex) K.SetV2Option(colorKey,hex) end,box)
    end)
    local chip = b:CreateTexture(nil,"ARTWORK")
    chip:SetPoint("TOPLEFT",4,-4)
    chip:SetPoint("BOTTOMRIGHT",-4,4)
    box:SetMaxLetters(6)
    box:SetScript("OnEditFocusLost",function(self)
        K.SetV2Option(colorKey,self:GetText())
        self:SetText(K.db.v2[colorKey])
    end)
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus(); self:SetText(K.db.v2[colorKey]) end)
    local function StepAlpha(delta)
        local cur = K.db.v2[alphaKey]
        K.SetV2Option(alphaKey,math.floor((cur+delta)*100+.5)/100)
    end
    local less = Button(panel,"-",546,y,22,function() StepAlpha(-.05) end)
    local value = Label(panel,"",569,y-4)
    value:SetWidth(38); value:SetJustifyH("CENTER")
    local more = Button(panel,"+",608,y,22,function() StepAlpha(.05) end)
    return {
        toggleKey=toggleKey, colorKey=colorKey, alphaKey=alphaKey,
        check=check, label=label, button=b, chip=chip, edit=box,
        less=less, value=value, more=more,
        SetShown=function(_,shown)
            if check then check:SetShown(shown) end
            label:SetShown(shown); b:SetShown(shown); box:SetShown(shown)
            less:SetShown(shown); value:SetShown(shown); more:SetShown(shown)
        end,
    }
end

local function Check(key, title, x, y)
    local b = CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate")
    b:SetPoint("TOPLEFT",x,y); b:SetSize(24,24)
    b.label = Label(panel,title,x+28,y-5)
    b:SetScript("OnClick",function(self) Apply(key,not not self:GetChecked()) end)
    panel[key] = b
    return b
end

local function V2Check(field, key, title, x, y, sharedKey)
    local b = CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate")
    b:SetPoint("TOPLEFT",x,y); b:SetSize(24,24)
    b.label = Label(panel,title,x+28,y-5)
    b:SetScript("OnClick",function(self)
        local val = not not self:GetChecked()
        if sharedKey then Apply(sharedKey,val) else K.SetV2Option(key,val) end
    end)
    panel[field] = b
    return b
end

local function DrawSpells(selected)
    local filtered = {}
    for _,spell in ipairs(K.spells or {}) do
        if query=="" or spell.name:lower():find(query,1,true) or (spell.group or ""):lower():find(query,1,true) then
            filtered[#filtered+1] = spell
        end
    end
    local pages = math.max(1,math.ceil(#filtered/PAGE_SIZE))
    page = math.min(page,pages)
    panel.class:SetText((K.className or K.class or "Class").." spells")
    panel.counter:SetText(page.." / "..pages)
    panel.prev:SetEnabled(page>1)
    panel.next:SetEnabled(page<pages)
    panel.empty:SetShown(#filtered==0)
    panel.empty:SetText(query=="" and "No damaging spells available." or "No matching spells.")
    for i,row in ipairs(panel.rows) do
        local spell = filtered[(page-1)*PAGE_SIZE+i]
        row.key = spell and spell.key
        row:SetShown(spell~=nil)
        if spell then
            row.icon:SetTexture(spell.icon or 134400)
            row.name:SetText(spell.name); row.group:SetText(spell.group or "")
            row.check:SetChecked(spell.key==selected[1] or spell.key==selected[2])
        end
    end
end

function K.RefreshSlotEstimates()
    if not panel or not panel:IsShown() then return end
    for _,slot in ipairs(panel.slots) do
        local key = slot.key
        local hint = ""
        if key and K.byKey[key] then
            if not K.GetDamageRows(key) then hint = "Estimate unavailable" end
        elseif key then
            hint = "Spell unavailable"
        end
        slot.hint:SetText(hint)
    end
end

function K.RefreshSettings()
    if not panel or not panel:IsShown() or not K.db then return end
    local isBlocks = K.db.mode == "blocks"
    local v2 = K.db.v2
    panel.modeBar:SetEnabled(isBlocks)
    panel.modeBlocks:SetEnabled(not isBlocks)
    panel.modeHeading:SetText(isBlocks and "v2: Overlay Blocks appearance" or "v1: Vertical Bar appearance")
    local selected = K.GetSelectedSpells()
    DrawSpells(selected)
    for i,slot in ipairs(panel.slots) do
        local key = selected[i]
        local spell = key and K.byKey and K.byKey[key]
        slot.key = key
        slot.name:SetText(spell and spell.name or key or "Empty")
        slot.clear:SetEnabled(key~=nil)
        for _,color in ipairs({"waitingcolor","readycolor"}) do
            local control = slot[color]
            local hex = ReadColor(key,color)
            local showV1 = key~=nil and not isBlocks
            control.label:SetShown(showV1)
            control.button:SetShown(showV1)
            control.edit:SetShown(showV1)
            PaintChip(control.chip,hex,1)
            if not control.edit:HasFocus() then control.edit:SetText(hex) end
        end
        if slot.v2Pairs then
            local rc,ra,wc,wa = K.GetV2SpellStyle(key)
            for _,pair in ipairs(slot.v2Pairs) do
                local ctl = slot[pair[1]]
                local hex = pair[1]=="readyColor" and rc or wc
                local alpha = pair[1]=="readyColor" and ra or wa
                ctl:SetShown(key~=nil and isBlocks)
                PaintChip(ctl.chip,hex,alpha)
                if not ctl.edit:HasFocus() then ctl.edit:SetText(hex) end
                ctl.value:SetText(math.floor(alpha*100+.5).."%")
                ctl.less:SetEnabled(alpha>0.05)
                ctl.more:SetEnabled(alpha<1)
            end
        end
    end
    K.RefreshSlotEstimates()

    -- v1-only appearance controls
    panel.estLabel:SetShown(not isBlocks)
    panel.estimate:SetShown(not isBlocks)
    panel.estimate:SetText(estimateNames[K.db.estimate])
    for _,key in ipairs({"lineborder","thickness","scale"}) do
        local control = panel[key]
        local value = K.db[key]
        control:SetShown(not isBlocks)
        control.value:SetText(key=="scale" and (math.floor(value*100+.5).."%") or tostring(value))
        control.less:SetEnabled(value>control.low); control.more:SetEnabled(value<control.high)
    end
    panel.amounts:SetShown(not isBlocks); panel.amounts.label:SetShown(not isBlocks)
    panel.amounts:SetChecked(K.db.amounts)
    panel.targetFrame:SetShown(not isBlocks); panel.targetFrame.label:SetShown(not isBlocks)
    panel.targetFrame:SetChecked(K.db.targetFrame)
    panel.enabled:SetShown(not isBlocks); panel.enabled.label:SetShown(not isBlocks)
    panel.enabled:SetChecked(K.db.enabled)

    -- v2-only appearance + Incoming Cast Preview controls
    panel.v2EstLabel:SetShown(isBlocks)
    panel.v2Estimate:SetShown(isBlocks)
    panel.v2Estimate:SetText(estimateNames[K.db.estimate])
    panel.v2Scale:SetShown(isBlocks)
    panel.v2Scale.value:SetText(math.floor(v2.scale*100+.5).."%")
    panel.v2Scale.less:SetEnabled(v2.scale>panel.v2Scale.low)
    panel.v2Scale.more:SetEnabled(v2.scale<panel.v2Scale.high)
    panel.v2Amounts:SetShown(isBlocks); panel.v2Amounts.label:SetShown(isBlocks); panel.v2Amounts:SetChecked(v2.amounts)
    panel.v2EdgeLine:SetShown(isBlocks); panel.v2EdgeLine.label:SetShown(isBlocks); panel.v2EdgeLine:SetChecked(v2.edgeLine)
    panel.v2Gradient:SetShown(isBlocks); panel.v2Gradient.label:SetShown(isBlocks); panel.v2Gradient:SetChecked(v2.gradient)
    panel.v2NoOverlap:SetShown(isBlocks); panel.v2NoOverlap.label:SetShown(isBlocks); panel.v2NoOverlap:SetChecked(v2.noOverlap)
    panel.edgeThickness:SetShown(isBlocks)
    panel.edgeThickness.value:SetText(string.format("%.2f",v2.edgeThickness):gsub("0+$",""):gsub("%.$",""))
    panel.edgeThickness.less:SetEnabled(v2.edgeThickness>panel.edgeThickness.low)
    panel.edgeThickness.more:SetEnabled(v2.edgeThickness<panel.edgeThickness.high)
    panel.v2CastHeader:SetShown(isBlocks)
    panel.v2CastPreview:SetShown(isBlocks); panel.v2CastPreview.label:SetShown(isBlocks); panel.v2CastPreview:SetChecked(v2.castPreview)
    local previewOn = isBlocks and v2.castPreview
    for _,band in ipairs(panel.v2Bands) do
        band:SetShown(previewOn)
        if band.check then band.check:SetChecked(v2[band.toggleKey]) end
        local hex,alpha = v2[band.colorKey],v2[band.alphaKey]
        PaintChip(band.chip,hex,alpha)
        if not band.edit:HasFocus() then band.edit:SetText(hex) end
        band.value:SetText(math.floor(alpha*100+.5).."%")
        band.less:SetEnabled(alpha>0.05); band.more:SetEnabled(alpha<1)
    end
    panel.minOffset:SetShown(previewOn)
    panel.minOffset.value:SetText(v2.minOffset>0 and ("+"..v2.minOffset.."%") or (v2.minOffset.."%"))
    panel.minOffset.less:SetEnabled(v2.minOffset>-100); panel.minOffset.more:SetEnabled(v2.minOffset<100)
    local projOn = previewOn and v2.showProjectiles
    panel.v2ProjEdgeLine:SetShown(projOn); panel.v2ProjEdgeLine.label:SetShown(projOn); panel.v2ProjEdgeLine:SetChecked(v2.projEdgeLine)
    panel.v2TargetFrame:SetShown(isBlocks); panel.v2TargetFrame.label:SetShown(isBlocks); panel.v2TargetFrame:SetChecked(K.db.targetFrame)
    panel.v2Enabled:SetShown(isBlocks); panel.v2Enabled.label:SetShown(isBlocks); panel.v2Enabled:SetChecked(K.db.enabled)

    panel.note:SetText(isBlocks and
        "Kill blocks span 0 to threshold; cast & projectile preview trails inward from current HP." or
        "Choose up to two spells. Clear both slots to hide their markers.")
end

local function CreatePanel()
    panel=CreateFrame("Frame","KillConfirmedSettings",UIParent,"BackdropTemplate")
    panel:Hide()
    panel:SetSize(676,638)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true); panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    panel:SetBackdropColor(.075,.08,.09,.98);panel:SetBackdropBorderColor(.35,.36,.4)
    local kcIcon=panel:CreateTexture(nil,"ARTWORK")
    kcIcon:SetPoint("TOPLEFT",14,-10);kcIcon:SetSize(24,24)
    kcIcon:SetTexture("Interface\\AddOns\\KillConfirmed\\Icon")
    if kcIcon.SetTexCoord then kcIcon:SetTexCoord(0.03,0.97,0.03,0.97) end
    panel.headerIcon=kcIcon
    Label(panel,K.title,44,-14,"GameFontNormalLarge")
    local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-2,-2);close:SetScript("OnClick",function() panel:Hide() end)

    panel.modeBar=Button(panel,"v1: Vertical Bar",337,-42,154,function() Apply("mode","bar") end)
    panel.modeBlocks=Button(panel,"v2: Overlay Blocks",497,-42,160,function() Apply("mode","blocks") end)

    panel.class=Label(panel,"",16,-53,"GameFontNormal")
    Label(panel,"Filter",16,-81)
    panel.search=Edit(panel,63,-76,246)
    panel.search:SetScript("OnTextChanged",function(self)
        query=self:GetText():lower();page=1;K.RefreshSettings()
    end)
    panel.rows={}
    for i=1,PAGE_SIZE do
        local row=CreateFrame("Button",nil,panel)
        row:SetPoint("TOPLEFT",12,-103-(i-1)*32)
        row:SetSize(301,31);row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        row.check=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
        row.check:SetSize(23,23);row.check:SetPoint("LEFT",0,0);row.check:EnableMouse(false)
        row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetSize(24,24);row.icon:SetPoint("LEFT",27,0)
        row.name=Label(row,"",57,-1);row.name:SetWidth(244);row.name:SetWordWrap(false)
        row.group=Label(row,"",57,-16,"GameFontDisableSmall");row.group:SetWidth(244);row.group:SetWordWrap(false)
        row:SetScript("OnClick",function(self) if self.key then Toggle(self.key) end end)
        panel.rows[i]=row
    end
    panel.empty=Label(panel,"",18,-123)
    panel.prev=Button(panel,"<",16,-337,36,function() page=page-1;K.RefreshSettings() end)
    panel.counter=Label(panel,"",55,-342)
    panel.counter:SetWidth(216);panel.counter:SetJustifyH("CENTER")
    panel.next=Button(panel,">",273,-337,36,function() page=page+1;K.RefreshSettings() end)

    Label(panel,"Selected spells",337,-73,"GameFontNormal")
    panel.slots={}
    for i=1,2 do
        local y=-95-(i-1)*80
        Label(panel,tostring(i),337,y-4,"GameFontNormal")
        local slot={name=Label(panel,"",355,y-1),hint=Label(panel,"",355,y-14,"GameFontHighlightSmall")}
        slot.name:SetWidth(220);slot.name:SetWordWrap(false)
        slot.clear=Button(panel,"Clear",604,y,52,function() if slot.key then Toggle(slot.key) end end)
        ColorControl(slot,"waitingcolor","Not ready color",y-28)
        ColorControl(slot,"readycolor","Ready color",y-54)
        V2SlotControl(slot,"waitingColor","waitingAlpha","Wait",y-28)
        V2SlotControl(slot,"readyColor","readyAlpha","Ready",y-53)
        slot.v2Pairs={{"waitingColor","waitingAlpha"},{"readyColor","readyAlpha"}}
        panel.slots[i]=slot
    end

    panel.modeHeading=Label(panel,"",337,-255,"GameFontNormal")
    local function CycleEstimate()
        for i,value in ipairs(estimates) do
            if value==K.db.estimate then Apply("estimate",estimates[i%#estimates+1]);return end
        end
    end

    -- v1 controls
    panel.estLabel=Label(panel,"Damage estimate",337,-279)
    panel.estimate=Button(panel,"",484,-274,108,CycleEstimate)
    Stepper("lineborder","Outline thickness",-300,0,8,.5)
    Stepper("thickness","Bar thickness",-326,1,20,.5)
    Stepper("scale","Marker scale",-352,.5,2,.1)
    Check("amounts","Show damage numbers",333,-378)
    Check("targetFrame","Show on target frame",333,-404)
    Check("enabled","Enable markers",333,-430)

    -- v2 controls (cleanly isolated from v1)
    panel.v2EstLabel=Label(panel,"Kill block estimate",337,-279)
    panel.v2Estimate=Button(panel,"",514,-274,104,CycleEstimate)
    V2Stepper("scale","Number scale",-300,.5,2,.1)
    V2Check("v2Amounts","amounts","Show numbers",333,-326)
    V2Check("v2EdgeLine","edgeLine","Edge line",495,-326)
    V2Check("v2Gradient","gradient","Bar gradient",333,-352)
    V2Check("v2NoOverlap","noOverlap","No overlap",495,-352)
    V2Stepper("edgeThickness","Edge thickness",-378,.25,10,.25)
    panel.v2CastHeader=Label(panel,"Incoming cast preview",337,-407,"GameFontNormal")
    V2Check("v2CastPreview","castPreview","Enable",512,-403)
    panel.v2Bands={
        V2BandRow(nil,"coreColor","coreAlpha","Core (0-Min)",-431),
        V2BandRow("showMax","maxColor","maxAlpha","Max range",-457),
        V2BandRow("showProjectiles","projColor","projAlpha","Projectiles",-483),
    }
    V2Stepper("minOffset","Min offset",-509,-100,100,5)
    V2Check("v2ProjEdgeLine","projEdgeLine","Projectile edge",333,-535)
    V2Check("v2TargetFrame","targetFrame","Show on target frame",333,-563,"targetFrame")
    V2Check("v2Enabled","enabled","Enable overlays",333,-589,"enabled")

    panel.note=Label(panel,"",16,-614,"GameFontHighlightSmall")
    panel.note:SetWidth(644)
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="KillConfirmedSettings" end
end

function K.OpenSettings()
    if not K.db then return end
    if not panel then CreatePanel() end
    panel:Show();panel:Raise();K.RefreshSettings()
end
SLASH_KILLCONFIRMED1="/kc"
SLASH_KILLCONFIRMED2="/killconfirmed"
SlashCmdList.KILLCONFIRMED=function(msg)
    local cmd,arg=type(msg)=="string" and msg:match("^%s*(%S*)%s*(.-)%s*$") or "",""
    cmd=(cmd or ""):lower()
    if cmd=="mirror" and K.DebugMirror then K.DebugMirror(); return end
    if (cmd=="debug" or cmd=="inspect") and K.DebugSpells then K.DebugSpells(arg); return end
    K.OpenSettings()
end

local function Register()
    if not ArchmageX or type(ArchmageX.Register)~="function" then return end
    ArchmageX:Register(ADDON,{
        title=K.title, version=K.version, alias="kc", icon="Interface\\AddOns\\KillConfirmed\\Icon",
        description="Mark estimated spell damage on your target's health bar.",
        settings=K.OpenSettings,open=K.OpenSettings,
        isEnabled=function() return K.db and K.db.enabled end,
        setEnabled=function(v) if K.db then Apply("enabled",not not v) end end,
    })
end
Register()
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
    if name==ADDON or name=="ArchmageX" then Register() end
end)
