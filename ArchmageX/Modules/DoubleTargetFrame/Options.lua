local _, _AMX = ...; local D = _AMX and _AMX.Module and _AMX.Module("DoubleTargetFrame") or _AMX

local checks={
    {"enabled","Show DoubleTargetFrame"},{"locked","Lock Position"},
    {"power","Show Resource Bars"},{"targettarget","Show Target of Target"},
    {"cast","Show Target Cast Bar"},{"hideOriginal","Hide Original Player / Target Frames"},
    {"buffs","Show Target Buffs"},{"debuffs","Show Target Debuffs"},
    {"playerBuffs","Show Your Buffs"},{"playerDebuffs","Show Your Debuffs"},
    {"swing","Target Swing Timer (Estimated)"},{"topCenter","Lock to Screen Top Center"},
    {"barChanges","Animate Recent Bar Changes"},{"healPreview","Incoming Heal Preview"},
    {"costPreview","Your Resource Cost Preview"},{"shields","Shield Overlay and Text"},
    {"regenText","Your Regen in Bar Text"},{"progressiveChunks","Progressive Chunking"},
}
local sliders={
    {key="width",label="Width",step=10,format=function(v) return string.format("%.0f",v) end},
    {key="scale",label="Scale",step=0.05,format=function(v) return string.format("%.0f%%",v*100) end},
    {key="barHeight",label="Health Bar Height",step=1,format=function(v) return string.format("%.0f",v) end},
    {key="opacity",label="Background Opacity",step=0.05,format=function(v) return string.format("%.0f%%",v*100) end},
    {key="auraSize",label="Aura Icon Size",step=1,format=function(v) return string.format("%.0f",v) end},
    {key="auraRows",label="Visible Rows per Aura Box",step=1,format=function(v) return string.format("%.0f",v) end},
    {key="changeHold",label="Change Hold Time",step=0.1,format=function(v) return string.format("%.1fs",v) end},
    {key="chunkMultiplier",label="Progressive Chunk Multiplier (Hold Time × Multiplier)",step=0.1,format=function(v) return string.format("×%.1f",v) end},
}
local function Status()
    if D.pending then return "Changes pending until combat ends." end
    if D.db.topCenter then return "Top-center anchor active. Unlock to restore free positioning." end
    return "Drag the header to move it. L locks; U unlocks. /dtf unlock"
end
function D.RefreshOptions()
    local panel=D.options;if not panel then return end
    panel.refreshing=true
    for _,item in ipairs(panel.checks) do
        item.widget:SetChecked(item.key=="locked" and D.IsLocked() or D.db[item.key])
    end
    for _,item in ipairs(panel.sliders) do
        item.widget:SetValue(D.db[item.key]);item.value:SetText(item.format(D.db[item.key]))
        if item.updateFill then item.updateFill(D.db[item.key]) end
    end
    panel.status:SetText(Status())
    panel.refreshing=false
end
function D.ShowOptions()
    if not D.db then D.LoadSettings() end
    if not D.root then D.openOptionsWhenReady=true;D.Say("The display will initialize after combat ends.");return end
    if not D.options then
        D.SyncTheme()
        local C=D.UI.C
        local panel=CreateFrame("Frame","DoubleTargetFrameOptions",UIParent);D.options=panel
        local checkRows=math.ceil(#checks/2)
        panel:SetSize(512,188+checkRows*26+#sliders*46);panel:SetPoint("CENTER");panel:SetFrameStrata("DIALOG")
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(panel) elseif panel.SetToplevel then panel:SetToplevel(true) end
        panel:SetClampedToScreen(true);panel:EnableMouse(true);panel:SetMovable(true)
        panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart",function(self) self:StartMoving() end)
        panel:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        D.Panel(panel,0.98,true,{crown=true,corners=true,headerH=38,footerH=44})
        local title=D.Font(panel,14,C.text);title:SetPoint("TOPLEFT",46,-15)
        title:SetText("DOUBLE TARGET FRAME")
        local pill=CreateFrame("Frame",nil,panel);pill:SetSize(48,18);pill:SetPoint("LEFT",title,"RIGHT",10,0)
        pill.bg=D.UI.Fill(pill,"BACKGROUND",C.accentPill);pill.bg:SetAllPoints(pill)
        pill.border=D.UI.Border(pill,C.accentDim,"BORDER",0)
        local vtext=D.Font(pill,10,C.accentBright);vtext:SetPoint("CENTER");vtext:SetJustifyH("CENTER");vtext:SetText("v"..D.version)
        D.UI.OnTheme(function()
            pill.bg:SetColorTexture(unpack(C.accentPill))
            pill.border:SetColor(C.accentDim)
            vtext:SetTextColor(unpack(C.accentBright))
        end)
        D.Button(panel,"X",24,function() panel:Hide() end,"close"):SetPoint("TOPRIGHT",-12,-11)
        local subtitle=D.Font(panel,10,C.muted);subtitle:SetPoint("TOPLEFT",18,-50)
        subtitle:SetText("Appearance and visibility")
        panel.checks={};panel.sliders={}
        for i,item in ipairs(checks) do
            local col=(i-1)%2;local row=math.floor((i-1)/2)
            local key=item[1]
            local button=D.CheckBox(panel,function(self)
                if panel.refreshing then return end
                local checked=self:GetChecked()==true
                if key=="locked" then D.SetLocked(checked)
                else D.db[key]=checked;D.RequestApply();D.RefreshOptions() end
            end)
            button:SetPoint("TOPLEFT",18+col*240,-72-row*26)
            local label=D.Font(panel,10.5,C.text);label:SetPoint("LEFT",button,"RIGHT",8,0)
            label:SetSize(208,18);label:SetText(item[2])
            panel.checks[#panel.checks+1]={key=key,widget=button}
        end
        local y=-96-checkRows*26
        for _,spec in ipairs(sliders) do
            local key=spec.key
            local minV,maxV=D.limits[key][1],D.limits[key][2]
            local label=D.Font(panel,11,C.text);label:SetPoint("TOPLEFT",18,y);label:SetText(spec.label)
            local value=D.Font(panel,10.5,C.accentBright);value:SetPoint("TOPRIGHT",-18,y);value:SetJustifyH("RIGHT")
            local slider=CreateFrame("Slider",nil,panel)
            slider:SetOrientation("HORIZONTAL");slider:SetSize(472,16)
            slider:SetPoint("TOPLEFT",18,y-18)
            slider:SetMinMaxValues(minV,maxV)
            slider:SetValueStep(spec.step)
            if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
            slider:EnableMouse(true)
            local track=D.UI.Fill(slider,"BACKGROUND",C.well)
            track:SetHeight(4);track:SetPoint("LEFT",0,0);track:SetPoint("RIGHT",0,0)
            local trackTop=D.UI.Fill(slider,"BORDER",C.hairline);trackTop:SetHeight(1);trackTop:SetPoint("LEFT",0,2);trackTop:SetPoint("RIGHT",0,2)
            local trackBot=D.UI.Fill(slider,"BORDER",C.hairline);trackBot:SetHeight(1);trackBot:SetPoint("LEFT",0,-2);trackBot:SetPoint("RIGHT",0,-2)
            local fill=D.UI.Fill(slider,"ARTWORK",C.accent);fill:SetHeight(4);fill:SetPoint("LEFT",track,"LEFT",0,0);fill:SetWidth(1)
            local thumb=D.UI.Fill(slider,"OVERLAY",C.accentBright);thumb:SetSize(8,14)
            slider:SetThumbTexture(thumb)
            slider.fill=fill
            local function UpdateFill(number)
                local frac=(number-minV)/math.max(0.0001,maxV-minV)
                fill:SetWidth(math.max(1,472*math.max(0,math.min(1,frac))))
            end
            D.UI.OnTheme(function()
                fill:SetColorTexture(unpack(C.accent))
                thumb:SetColorTexture(unpack(C.accentBright))
                value:SetTextColor(unpack(C.accentBright))
            end)
            slider:SetScript("OnValueChanged",function(_,number)
                if panel.refreshing or not D.Number(number) then return end
                number=math.max(minV,math.min(maxV,number))
                number=math.floor(number/spec.step+0.5)*spec.step
                D.db[key]=number;value:SetText(spec.format(number));UpdateFill(number);D.RequestApply()
                panel.status:SetText(Status())
            end)
            panel.sliders[#panel.sliders+1]={key=key,widget=slider,value=value,format=spec.format,updateFill=UpdateFill}
            y=y-46
        end
        panel.status=D.Font(panel,10,C.muted)
        panel.status:SetPoint("BOTTOMLEFT",18,52);panel.status:SetSize(476,16)
        D.Button(panel,"Reset Position",120,function() D.ResetPosition();D.RefreshOptions() end):SetPoint("BOTTOMLEFT",16,12)
        D.Button(panel,"Close",84,function() panel:Hide() end,"accent"):SetPoint("BOTTOMRIGHT",-16,12)
        if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]="DoubleTargetFrameOptions" end
    end
    D.RefreshOptions();D.options:Show()
end
function D.Command(message)
    local cmd,arg=(message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd=cmd:lower()
    if not D.db then D.LoadSettings() end
    if cmd=="" or cmd=="options" or cmd=="settings" then D.ShowOptions()
    elseif cmd=="regen" then D.ManaRegenDiagnostics()
    elseif cmd=="lock" or cmd=="unlock" then
        D.SetLocked(cmd=="lock")
        D.Say(cmd=="lock" and "Position locked." or "Position unlocked. Drag the header out of combat.")
    elseif cmd=="top" then
        D.db.topCenter=true;D.RequestApply();D.RefreshOptions();D.Say("Locked to screen top center.")
    elseif cmd=="show" or cmd=="hide" then
        D.db.enabled=cmd=="show";D.RequestApply();D.RefreshOptions()
    elseif cmd=="reset" then D.ResetPosition();D.RefreshOptions();D.Say("Display position reset.")
    elseif cmd=="width" then
        local number=tonumber(arg)
        if D.Number(number) and number>=D.limits.width[1] and number<=D.limits.width[2] then
            D.db.width=math.floor(number+0.5);D.RequestApply();D.RefreshOptions()
        else D.Say("Use /dtf width "..D.limits.width[1].."-"..D.limits.width[2]..".") end
    else D.Say("/dtf: settings. Commands: lock, unlock, top, show, hide, reset, regen, width "..D.limits.width[1].."-"..D.limits.width[2]..".") end
end
SLASH_DOUBLETARGETFRAME1="/dtf"
SLASH_DOUBLETARGETFRAME2="/doubletargetframe"
SlashCmdList.DOUBLETARGETFRAME=D.Command
