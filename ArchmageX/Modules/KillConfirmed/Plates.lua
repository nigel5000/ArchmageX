local _, _AMX = ...; local K = _AMX and _AMX.Module and _AMX.Module("KillConfirmed") or _AMX
local plate, ticker
local selected = {}
local nameplateView={markers={{},{}}}
local targetView={markers={{},{}}}
local views={nameplateView,targetView}
local platesByUnit = {}

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and Public(value) then return value end
end

local function Accessible(frame)
    return Public(frame) and type(frame) == "table" and Read(frame.IsForbidden,frame) == false
end

local function Container(frame)
    return Public(frame) and type(frame) == "table" and (not frame.IsForbidden or Accessible(frame))
end

local function HealthBarForPlate(target)
    if not Accessible(target) then return end
    -- Plater can hand a plate back to Blizzard. Its external anchor follows
    -- that handoff, including the profile's choice to hide the health bar.
    local custom=target.unitFrame
    if Accessible(custom) and Public(custom.PlaterOnScreen) and custom.PlaterOnScreen==true
        and Accessible(custom.healthBar) then return custom.healthBar,custom.healthBar end
    local bridge=target.PlaterAnchorFrame
    if Accessible(bridge) then
        local bar=Read(bridge.GetParent,bridge)
        return bridge,Accessible(bar) and bar or nil
    end
    local unit=target.UnitFrame
    if Container(unit) then
        local bar=unit.healthBar
        if not Accessible(bar) and Container(unit.HealthBarsContainer) then bar=unit.HealthBarsContainer.healthBar end
        if Accessible(bar) then return bar,bar end
    end
end

local function TargetHealthBar()
    if Container(TargetFrame) then
        local content=TargetFrame.TargetFrameContent
        local main=Container(content) and content.TargetFrameContentMain
        if Container(main) then
            local bars=main.HealthBarsContainer
            if Container(bars) and Accessible(bars.HealthBar) then return bars.HealthBar end
            if Accessible(main.HealthBar) then return main.HealthBar end
        end
        if Accessible(TargetFrame.healthbar) then return TargetFrame.healthbar end
    end
    if Accessible(TargetFrameHealthBar) then return TargetFrameHealthBar end
end

local function RGB(hex)
    return tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,1
end

local function RGBA(hex,alpha)
    return tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,alpha or 1
end

local function SetLevel(frame,level)
    if frame and type(frame.SetFrameLevel)=="function" then frame:SetFrameLevel(level) end
end

local function GetLevel(frame)
    return frame and Read(frame.GetFrameLevel,frame) or 0
end

local function Clamp(value,lo,hi)
    return math.max(lo,math.min(hi,value))
end

local function NativeBar(parent)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(1,1,1,0)
    return bar
end

local function NewMarker(overlay)
    local scale=NativeBar(overlay)
    scale:SetAllPoints(overlay)
    local stem=CreateFrame("Frame",nil,scale)
    local content=CreateFrame("Frame",nil,stem)
    content:SetAllPoints(stem)
    local edge=content:CreateTexture(nil,"BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(.02,.02,.025,1)
    local base=content:CreateTexture(nil,"BORDER")
    local cover=NativeBar(content)
    cover:SetAllPoints(base)
    local label=content:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetTextColor(1,1,1)
    local font,size,flags=label:GetFont()
    return {scale=scale,stem=stem,content=content,base=base,cover=cover,label=label,font=font,fontSize=size,flags=flags}
end

-- Raw restricted combo points only enter native status bars. Their fill
-- textures clip the content so only the estimate for the actual count shows.
local function Gate(marker,index,points)
    if not marker.lower then
        local stem=marker.stem
        local lower=NativeBar(stem)
        lower:SetPoint("TOPLEFT",stem,"TOPLEFT",-180,80)
        lower:SetPoint("BOTTOMRIGHT",stem,"BOTTOMRIGHT",180,-80)
        lower:SetMinMaxValues(index-1,index)
        local clip=CreateFrame("Frame",nil,lower)
        clip:SetAllPoints(lower:GetStatusBarTexture())
        clip:SetClipsChildren(true)
        local upper=NativeBar(clip)
        upper:SetAllPoints(lower)
        upper:SetReverseFill(true)
        upper:SetMinMaxValues(index,index+1)
        local remainder=CreateFrame("Frame",nil,upper)
        remainder:SetPoint("TOPLEFT",upper,"TOPLEFT")
        remainder:SetPoint("BOTTOMRIGHT",upper:GetStatusBarTexture(),"BOTTOMLEFT")
        remainder:SetClipsChildren(true)
        marker.content:SetParent(remainder)
        marker.lower,marker.upper=lower,upper
    end
    marker.lower:SetValue(points)
    marker.upper:SetValue(points)
end

local function StyleMarker(view,marker,amount,lane,ready,waiting,cfg,labelText,coverLo,coverHi,swapCover)
    local db=cfg or K.db
    local overlay,vertical,reverse=view.overlay,view.vertical,view.reverse
    local breadth
    if vertical then breadth=overlay:GetWidth() else breadth=overlay:GetHeight() end
    if not Public(breadth) or type(breadth)~="number" then breadth=0 end
    local size=db.scale
    local txt=db.amounts and (labelText or tostring(amount)) or ""
    local cLo=coverLo or amount
    local cHi=coverHi or (amount+1)
    local swap=swapCover==true
    if marker.vertical==vertical and marker.reverse==reverse and marker.lane==lane
        and marker.breadth==breadth and marker.size==size and marker.border==db.lineborder
        and marker.thickness==db.thickness and marker.ready==ready and marker.waiting==waiting
        and marker.amount==amount and marker.numbers==db.amounts and marker.labelText==txt
        and marker.coverLo==cLo and marker.coverHi==cHi and marker.swapCover==swap then return end
    local stem,texture=marker.stem,marker.scale:GetStatusBarTexture()
    marker.scale:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
    marker.scale:SetReverseFill(reverse)
    stem:ClearAllPoints()
    local first,second=lane=="first",lane=="second"
    local inset=math.min(db.lineborder*size,math.max(0,breadth*(lane=="full" and .5 or .25)-1))
    local width=db.thickness*size+2*inset
    if vertical then
        local edge=reverse and "BOTTOM" or "TOP"
        stem:SetPoint("LEFT",texture,second and edge or edge.."LEFT",second and size or -3*size,0)
        stem:SetPoint("RIGHT",texture,first and edge or edge.."RIGHT",first and -size or 3*size,0)
        stem:SetHeight(width)
    else
        local edge=reverse and "LEFT" or "RIGHT"
        stem:SetPoint("TOP",texture,second and edge or "TOP"..edge,0,second and -size or 3*size)
        stem:SetPoint("BOTTOM",texture,first and edge or "BOTTOM"..edge,0,first and size or -3*size)
        stem:SetWidth(width)
    end
    marker.base:ClearAllPoints()
    marker.base:SetPoint("TOPLEFT",stem,"TOPLEFT",inset,-inset)
    marker.base:SetPoint("BOTTOMRIGHT",stem,"BOTTOMRIGHT",-inset,inset)
    if swap then
        marker.base:SetColorTexture(RGB(waiting))
        marker.cover:SetStatusBarColor(RGB(ready))
    else
        marker.base:SetColorTexture(RGB(ready))
        marker.cover:SetStatusBarColor(RGB(waiting))
    end
    marker.cover:SetMinMaxValues(cLo,cHi)
    marker.label:ClearAllPoints()
    if vertical then
        marker.label:SetPoint(second and "LEFT" or "RIGHT",stem,second and "RIGHT" or "LEFT",second and size or -size,0)
    elseif second then marker.label:SetPoint("TOP",stem,"BOTTOM",0,-size)
    else marker.label:SetPoint("BOTTOM",stem,"TOP",0,size) end
    if marker.font and marker.fontSize and marker.size~=size then
        marker.label:SetFont(marker.font,marker.fontSize*size,marker.flags)
    end
    marker.label:SetText(txt)
    marker.vertical,marker.reverse,marker.lane=vertical,reverse,lane
    marker.breadth,marker.size,marker.border=breadth,size,db.lineborder
    marker.thickness,marker.ready,marker.waiting=db.thickness,ready,waiting
    marker.amount,marker.numbers=amount,db.amounts
    marker.cfg,marker.labelText,marker.coverLo,marker.coverHi,marker.swapCover=db,txt,cLo,cHi,swap
end

local function HideMarkers(view)
    for _,pool in ipairs(view.markers) do
        for _,marker in pairs(pool) do if marker.scale then marker.scale:Hide() end end
    end
end

local Now,SyncTextMirror,HideCastPreview

local function ClearPushedAnchors(view)
    for _,pool in ipairs(view.blockMarkers or {}) do
        for _,marker in pairs(pool) do
            if marker.pushScale then
                marker.pushScale:ClearAllPoints()
                marker.pushScale:Hide()
            end
            if marker.pushLabelWrap then marker.pushLabelWrap:Hide() end
        end
    end
end

local function ClearTextMirror(view)
    if not view.textMirror or not view.textMirror.pool then return end
    for _,dst in ipairs(view.textMirror.pool) do
        dst:ClearAllPoints()
        dst:Hide()
        dst.posKey,dst.src,dst.constrained,dst.anchorH=nil,nil,nil,nil
    end
end

local function HideBlockLayers(view)
    if HideCastPreview then HideCastPreview(view) end
    ClearPushedAnchors(view)
    ClearTextMirror(view)
    if view.blockClip then view.blockClip:Hide() end
    if view.textMirror then view.textMirror:Hide() end
    if view.blockLabels then view.blockLabels:Hide() end
end

local function EnsureBlockLayers(view)
    local base=GetLevel(view.overlay)
    if not view.blockClip then
        local clip=CreateFrame("Frame",nil,view.overlay)
        clip:SetAllPoints(view.overlay)
        clip:EnableMouse(false)
        if type(clip.SetClipsChildren)=="function" then clip:SetClipsChildren(true) end
        local textMirror=CreateFrame("Frame",nil,view.overlay)
        textMirror:SetAllPoints(view.overlay)
        textMirror:EnableMouse(false)
        textMirror.pool={}
        local mirrorAcc=0
        textMirror:SetScript("OnUpdate",function(_,dt)
            if type(dt)=="number" then
                mirrorAcc=mirrorAcc+dt
                if mirrorAcc<0.05 then return end
                mirrorAcc=0
            end
            SyncTextMirror(view)
        end)
        local labels=CreateFrame("Frame",nil,view.overlay)
        labels:SetAllPoints(view.overlay)
        labels:EnableMouse(false)
        local hpTrack=NativeBar(clip)
        hpTrack:SetAllPoints(clip)
        view.blockClip,view.textMirror,view.blockLabels,view.hpTrack=clip,textMirror,labels,hpTrack
        view.blockMarkers={{},{}}
        view.blockBaseLevel=nil
    end
    if view.blockBaseLevel~=base then
        SetLevel(view.blockClip,base+1)
        SetLevel(view.textMirror,base+33)
        SetLevel(view.blockLabels,base+36)
        SetLevel(view.hpTrack,base+1)
        view.blockBaseLevel=base
    end
    view.blockClip:Show()
    view.textMirror:Show()
    view.blockLabels:Show()
end

local function CreateBlockFill(body)
    local waitGate=NativeBar(body)
    waitGate:SetAllPoints(body)
    local waitClip=CreateFrame("Frame",nil,waitGate)
    waitClip:SetAllPoints(waitGate:GetStatusBarTexture())
    if type(waitClip.SetClipsChildren)=="function" then waitClip:SetClipsChildren(true) end
    local waitFill=waitClip:CreateTexture(nil,"ARTWORK")
    waitFill:SetAllPoints(body)
    local waitEdge=waitClip:CreateTexture(nil,"OVERLAY")
    local waitTopLine=waitClip:CreateTexture(nil,"ARTWORK",nil,1)
    local readyGate=NativeBar(body)
    readyGate:SetAllPoints(body)
    readyGate:SetReverseFill(true)
    local readyClip=CreateFrame("Frame",nil,readyGate)
    readyClip:SetPoint("TOPLEFT",readyGate,"TOPLEFT",0,0)
    readyClip:SetPoint("BOTTOMRIGHT",readyGate:GetStatusBarTexture(),"BOTTOMLEFT",0,0)
    if type(readyClip.SetClipsChildren)=="function" then readyClip:SetClipsChildren(true) end
    local readyFill=readyClip:CreateTexture(nil,"ARTWORK")
    readyFill:SetAllPoints(body)
    local readyEdge=readyClip:CreateTexture(nil,"OVERLAY")
    local readyTopLine=readyClip:CreateTexture(nil,"ARTWORK",nil,1)
    return waitGate,waitFill,waitEdge,waitTopLine,readyGate,readyFill,readyEdge,readyTopLine
end

local function NewBlockMarker(view)
    local clip=view.blockClip
    local scale=NativeBar(clip)
    scale:SetAllPoints(clip)
    local span=CreateFrame("Frame",nil,scale)
    span:SetAllPoints(scale:GetStatusBarTexture())
    local unpushGate=NativeBar(span)
    unpushGate:SetAllPoints(span)
    local unpushClip=CreateFrame("Frame",nil,unpushGate)
    unpushClip:SetAllPoints(unpushGate:GetStatusBarTexture())
    if type(unpushClip.SetClipsChildren)=="function" then unpushClip:SetClipsChildren(true) end
    local body=CreateFrame("Frame",nil,unpushClip)
    body:SetAllPoints(span)
    local waitGate,waitFill,waitEdge,waitTopLine,readyGate,readyFill,readyEdge,readyTopLine=CreateBlockFill(body)
    local labelWrap=CreateFrame("Frame",nil,view.blockLabels)
    labelWrap:SetAllPoints(span)
    local unpushLblGate=NativeBar(labelWrap)
    unpushLblGate:SetPoint("TOPLEFT",labelWrap,"TOPLEFT",-180,80)
    unpushLblGate:SetPoint("BOTTOMRIGHT",labelWrap,"BOTTOMRIGHT",180,-80)
    local unpushLblClip=CreateFrame("Frame",nil,unpushLblGate)
    unpushLblClip:SetAllPoints(unpushLblGate:GetStatusBarTexture())
    if type(unpushLblClip.SetClipsChildren)=="function" then unpushLblClip:SetClipsChildren(true) end
    local label=unpushLblClip:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetTextColor(1,1,1)
    local font,size,flags=label:GetFont()
    return {
        scale=scale,span=span,unpushGate=unpushGate,unpushClip=unpushClip,body=body,
        waitGate=waitGate,waitFill=waitFill,waitEdge=waitEdge,waitTopLine=waitTopLine,
        readyGate=readyGate,readyFill=readyFill,readyEdge=readyEdge,readyTopLine=readyTopLine,
        labelWrap=labelWrap,unpushLblGate=unpushLblGate,unpushLblClip=unpushLblClip,
        label=label,font=font,fontSize=size,flags=flags,
    }
end

local function EnsurePushedMarker(view,marker)
    if marker.pushScale then return end
    local clip=view.blockClip
    local pushScale=NativeBar(clip)
    local pushSpan=CreateFrame("Frame",nil,pushScale)
    pushSpan:SetAllPoints(pushScale:GetStatusBarTexture())
    local pushGate=NativeBar(pushSpan)
    pushGate:SetAllPoints(pushSpan)
    pushGate:SetReverseFill(true)
    local pushClip=CreateFrame("Frame",nil,pushGate)
    pushClip:SetPoint("TOPLEFT",pushGate,"TOPLEFT",0,0)
    pushClip:SetPoint("BOTTOMRIGHT",pushGate:GetStatusBarTexture(),"BOTTOMLEFT",0,0)
    if type(pushClip.SetClipsChildren)=="function" then pushClip:SetClipsChildren(true) end
    local pushNoOverlapGate=NativeBar(pushClip)
    pushNoOverlapGate:SetAllPoints(pushSpan)
    local pushNoOverlapClip=CreateFrame("Frame",nil,pushNoOverlapGate)
    pushNoOverlapClip:SetAllPoints(pushNoOverlapGate:GetStatusBarTexture())
    if type(pushNoOverlapClip.SetClipsChildren)=="function" then pushNoOverlapClip:SetClipsChildren(true) end
    local pushBody=CreateFrame("Frame",nil,pushNoOverlapClip)
    pushBody:SetAllPoints(pushSpan)
    local wGate,wFill,wEdge,wTopLine,rGate,rFill,rEdge,rTopLine=CreateBlockFill(pushBody)
    local pushLabelWrap=CreateFrame("Frame",nil,view.blockLabels)
    pushLabelWrap:SetAllPoints(pushSpan)
    local pushLblLower=NativeBar(pushLabelWrap)
    pushLblLower:SetPoint("TOPLEFT",pushLabelWrap,"TOPLEFT",-180,80)
    pushLblLower:SetPoint("BOTTOMRIGHT",pushLabelWrap,"BOTTOMRIGHT",180,-80)
    local pushLblLowerClip=CreateFrame("Frame",nil,pushLblLower)
    pushLblLowerClip:SetAllPoints(pushLblLower:GetStatusBarTexture())
    if type(pushLblLowerClip.SetClipsChildren)=="function" then pushLblLowerClip:SetClipsChildren(true) end
    local pushLblUpper=NativeBar(pushLblLowerClip)
    pushLblUpper:SetAllPoints(pushLblLower)
    pushLblUpper:SetReverseFill(true)
    local pushLblUpperClip=CreateFrame("Frame",nil,pushLblUpper)
    pushLblUpperClip:SetPoint("TOPLEFT",pushLblUpper,"TOPLEFT",0,0)
    pushLblUpperClip:SetPoint("BOTTOMRIGHT",pushLblUpper:GetStatusBarTexture(),"BOTTOMLEFT",0,0)
    if type(pushLblUpperClip.SetClipsChildren)=="function" then pushLblUpperClip:SetClipsChildren(true) end
    local pushLabel=pushLblUpperClip:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    pushLabel:SetTextColor(1,1,1)
    marker.pushScale,marker.pushSpan=pushScale,pushSpan
    marker.pushGate,marker.pushClip,marker.pushNoOverlapGate,marker.pushNoOverlapClip,marker.pushBody=pushGate,pushClip,pushNoOverlapGate,pushNoOverlapClip,pushBody
    marker.pushWaitGate,marker.pushWaitFill,marker.pushWaitEdge,marker.pushWaitTopLine=wGate,wFill,wEdge,wTopLine
    marker.pushReadyGate,marker.pushReadyFill,marker.pushReadyEdge,marker.pushReadyTopLine=rGate,rFill,rEdge,rTopLine
    marker.pushLabelWrap,marker.pushLblLower,marker.pushLblUpper=pushLabelWrap,pushLblLower,pushLblUpper
    marker.pushLblUpperClip,marker.pushLabel=pushLblUpperClip,pushLabel
end

-- Wrap both the clipped block body and its unclipped damage label with
-- independent combo-point gates so restricted counts never show inactive ranks.
local function SetupGate(host,content)
    local lower=NativeBar(host)
    lower:SetPoint("TOPLEFT",host,"TOPLEFT",-180,80)
    lower:SetPoint("BOTTOMRIGHT",host,"BOTTOMRIGHT",180,-80)
    local clip=CreateFrame("Frame",nil,lower)
    clip:SetAllPoints(lower:GetStatusBarTexture())
    if type(clip.SetClipsChildren)=="function" then clip:SetClipsChildren(true) end
    local upper=NativeBar(clip)
    upper:SetAllPoints(lower)
    upper:SetReverseFill(true)
    local remainder=CreateFrame("Frame",nil,upper)
    remainder:SetPoint("TOPLEFT",upper,"TOPLEFT")
    remainder:SetPoint("BOTTOMRIGHT",upper:GetStatusBarTexture(),"BOTTOMLEFT")
    if type(remainder.SetClipsChildren)=="function" then remainder:SetClipsChildren(true) end
    content:SetParent(remainder)
    return lower,upper
end

local function GateBlock(marker,index,points)
    if not marker.lower then
        marker.lower,marker.upper=SetupGate(marker.unpushClip,marker.body)
        marker.lower:SetMinMaxValues(index-1,index)
        marker.upper:SetMinMaxValues(index,index+1)
        marker.lblLower,marker.lblUpper=SetupGate(marker.unpushLblClip,marker.label)
        marker.lblLower:SetMinMaxValues(index-1,index)
        marker.lblUpper:SetMinMaxValues(index,index+1)
    end
    marker.lower:SetValue(points);marker.upper:SetValue(points)
    marker.lblLower:SetValue(points);marker.lblUpper:SetValue(points)
    if marker.pushScale then
        if not marker.pushLower then
            marker.pushLower,marker.pushUpper=SetupGate(marker.pushNoOverlapClip,marker.pushBody)
            marker.pushLower:SetMinMaxValues(index-1,index)
            marker.pushUpper:SetMinMaxValues(index,index+1)
            marker.pushComboLblLower,marker.pushComboLblUpper=SetupGate(marker.pushLblUpperClip,marker.pushLabel)
            marker.pushComboLblLower:SetMinMaxValues(index-1,index)
            marker.pushComboLblUpper:SetMinMaxValues(index,index+1)
        end
        marker.pushLower:SetValue(points);marker.pushUpper:SetValue(points)
        marker.pushComboLblLower:SetValue(points);marker.pushComboLblUpper:SetValue(points)
    end
end

local function AnchorEdgeLine(edge,body,vertical,reverse,thickness)
    thickness=thickness or 1
    edge:ClearAllPoints()
    if vertical then
        local pt=reverse and "BOTTOM" or "TOP"
        edge:SetPoint(pt.."LEFT",body,pt.."LEFT",0,0)
        edge:SetPoint(pt.."RIGHT",body,pt.."RIGHT",0,0)
        edge:SetHeight(thickness)
    else
        local pt=reverse and "LEFT" or "RIGHT"
        edge:SetPoint("TOP"..pt,body,"TOP"..pt,0,0)
        edge:SetPoint("BOTTOM"..pt,body,"BOTTOM"..pt,0,0)
        edge:SetWidth(thickness)
    end
end

local function AnchorTopLine(line,region,vertical)
    line:ClearAllPoints()
    if vertical then
        line:SetPoint("TOPLEFT",region,"TOPLEFT",0,0)
        line:SetPoint("BOTTOMLEFT",region,"BOTTOMLEFT",0,0)
        line:SetWidth(1)
    else
        line:SetPoint("TOPLEFT",region,"TOPLEFT",0,0)
        line:SetPoint("TOPRIGHT",region,"TOPRIGHT",0,0)
        line:SetHeight(1)
    end
end

local function ApplyFillGradient(tex,r,g,b,a,vertical,useGradient,isStatusBar,bar)
    if useGradient==true and type(CreateColor)=="function" and tex and type(tex.SetGradient)=="function" then
        local topR,topG,topB=math.min(1,r*0.82+0.18),math.min(1,g*0.82+0.18),math.min(1,b*0.82+0.18)
        local botR,botG,botB=r*0.62,g*0.62,b*0.62
        if isStatusBar then bar:SetStatusBarColor(1,1,1,1) else tex:SetColorTexture(1,1,1,1) end
        local minC=vertical and CreateColor(topR,topG,topB,a) or CreateColor(botR,botG,botB,a)
        local maxC=vertical and CreateColor(botR,botG,botB,a) or CreateColor(topR,topG,topB,a)
        tex:SetGradient(vertical and "HORIZONTAL" or "VERTICAL",minC,maxC)
    else
        if tex and type(tex.SetVertexColor)=="function" then tex:SetVertexColor(1,1,1,1) end
        if isStatusBar then bar:SetStatusBarColor(r,g,b,a) else tex:SetColorTexture(r,g,b,a) end
    end
end

local function StyleBlockFill(waitGate,waitFill,waitEdge,waitTopLine,readyGate,readyFill,readyEdge,readyTopLine,amount,rc,ra,wc,wa,edgeLine,vertical,useGradient)
    local wr,wg,wb=RGBA(wc,wa)
    local rr,rg,rb=RGBA(rc,ra)
    ApplyFillGradient(waitFill,wr,wg,wb,wa,vertical,useGradient,false)
    waitEdge:SetColorTexture(wr,wg,wb,math.min(1,wa+0.35))
    if edgeLine==true then waitEdge:Show() else waitEdge:Hide() end
    waitTopLine:SetColorTexture(1,1,1,math.min(0.28,0.24*wa))
    if useGradient==true then waitTopLine:Show() else waitTopLine:Hide() end
    ApplyFillGradient(readyFill,rr,rg,rb,ra,vertical,useGradient,false)
    readyEdge:SetColorTexture(rr,rg,rb,math.min(1,ra+0.35))
    if edgeLine==true then readyEdge:Show() else readyEdge:Hide() end
    readyTopLine:SetColorTexture(1,1,1,math.min(0.28,0.24*ra))
    if useGradient==true then readyTopLine:Show() else readyTopLine:Hide() end
    waitGate:SetMinMaxValues(amount,amount+1)
    readyGate:SetMinMaxValues(amount,amount+1)
end

local function AnchorBlockLabel(label,anchorFrame,vertical,reverse,lane,size)
    local second=lane=="second"
    label:ClearAllPoints()
    if vertical then
        local side=reverse and "BOTTOM" or "TOP"
        label:SetPoint(second and "LEFT" or "RIGHT",anchorFrame,side..(second and "RIGHT" or "LEFT"),second and 2*size or -2*size,0)
    else
        local side=reverse and "LEFT" or "RIGHT"
        if second then label:SetPoint("TOP",anchorFrame,"BOTTOM"..side,0,-2*size)
        else label:SetPoint("BOTTOM",anchorFrame,"TOP"..side,0,2*size) end
    end
end

local function AnchorBlockBody(body,span,trimTex,vertical,reverse)
    body:ClearAllPoints()
    if not trimTex then
        body:SetAllPoints(span)
        return
    end
    if vertical then
        if reverse then
            body:SetPoint("TOPLEFT",trimTex,"BOTTOMLEFT",0,0)
            body:SetPoint("BOTTOMRIGHT",span,"BOTTOMRIGHT",0,0)
        else
            body:SetPoint("TOPLEFT",span,"TOPLEFT",0,0)
            body:SetPoint("BOTTOMRIGHT",trimTex,"TOPRIGHT",0,0)
        end
    elseif reverse then
        body:SetPoint("TOPLEFT",span,"TOPLEFT",0,0)
        body:SetPoint("BOTTOMRIGHT",trimTex,"BOTTOMLEFT",0,0)
    else
        body:SetPoint("TOPLEFT",trimTex,"TOPRIGHT",0,0)
        body:SetPoint("BOTTOMRIGHT",span,"BOTTOMRIGHT",0,0)
    end
end

local function StyleBlockMarker(view,marker,amount,lane,rc,ra,wc,wa,v2,trimTex,trimAmt)
    local vertical,reverse=view.vertical,view.reverse
    local size,edgeW=v2.scale,v2.edgeThickness or 1
    local activeTrim=(trimTex and trimAmt and amount>trimAmt) and trimTex or nil
    marker.scale:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
    marker.scale:SetReverseFill(reverse)
    marker.body:SetShown(not (trimTex and trimAmt and amount<=trimAmt))
    if marker.bodyTrimTex~=activeTrim or marker.vertical~=vertical or marker.reverse~=reverse then
        AnchorBlockBody(marker.body,marker.span,activeTrim,vertical,reverse)
        marker.bodyTrimTex=activeTrim
    end
    StyleBlockFill(marker.waitGate,marker.waitFill,marker.waitEdge,marker.waitTopLine,marker.readyGate,marker.readyFill,marker.readyEdge,marker.readyTopLine,amount,rc,ra,wc,wa,v2.edgeLine,vertical,v2.gradient)
    if marker.vertical~=vertical or marker.reverse~=reverse or marker.edgeThickness~=edgeW then
        AnchorEdgeLine(marker.waitEdge,marker.body,vertical,reverse,edgeW)
        AnchorEdgeLine(marker.readyEdge,marker.body,vertical,reverse,edgeW)
        AnchorTopLine(marker.waitTopLine,marker.body,vertical)
        AnchorTopLine(marker.readyTopLine,marker.body,vertical)
    end
    AnchorBlockLabel(marker.label,marker.span,vertical,reverse,lane,size)
    if marker.font and marker.fontSize and marker.size~=size then
        marker.label:SetFont(marker.font,marker.fontSize*size,marker.flags)
    end
    marker.label:SetText(v2.amounts and tostring(amount) or "")
    marker.vertical,marker.reverse,marker.lane=vertical,reverse,lane
    marker.size,marker.edgeThickness,marker.amount=size,edgeW,amount
    marker.trimTex,marker.trimAmt=trimTex,trimAmt
end

local function StylePushedMarker(view,marker,amount,lane,rc,ra,wc,wa,v2,trimTex,trimAmt)
    local vertical,reverse=view.vertical,view.reverse
    local size,edgeW=v2.scale,v2.edgeThickness or 1
    local activeTrim=(trimTex and trimAmt and amount>trimAmt) and trimTex or nil
    marker.pushBody:SetShown(not (trimTex and trimAmt and amount<=trimAmt))
    if marker.pushTrimTex~=activeTrim or marker.pushVertical~=vertical or marker.pushReverse~=reverse then
        AnchorBlockBody(marker.pushBody,marker.pushSpan,activeTrim,vertical,reverse)
        marker.pushTrimTex=activeTrim
    end
    StyleBlockFill(marker.pushWaitGate,marker.pushWaitFill,marker.pushWaitEdge,marker.pushWaitTopLine,marker.pushReadyGate,marker.pushReadyFill,marker.pushReadyEdge,marker.pushReadyTopLine,amount,rc,ra,wc,wa,v2.edgeLine,vertical,v2.gradient)
    if marker.pushVertical~=vertical or marker.pushReverse~=reverse or marker.pushEdgeThickness~=edgeW then
        AnchorEdgeLine(marker.pushWaitEdge,marker.pushBody,vertical,reverse,edgeW)
        AnchorEdgeLine(marker.pushReadyEdge,marker.pushBody,vertical,reverse,edgeW)
        AnchorTopLine(marker.pushWaitTopLine,marker.pushBody,vertical)
        AnchorTopLine(marker.pushReadyTopLine,marker.pushBody,vertical)
        marker.pushVertical,marker.pushReverse,marker.pushEdgeThickness=vertical,reverse,edgeW
    end
    AnchorBlockLabel(marker.pushLabel,marker.pushSpan,vertical,reverse,lane,size)
    if marker.font and marker.fontSize and marker.pushSize~=size then
        marker.pushLabel:SetFont(marker.font,marker.fontSize*size,marker.flags)
        marker.pushSize=size
    end
    marker.pushLabel:SetText(v2.amounts and tostring(amount) or "")
end

local function BarGeometry(view)
    local overlay=view.overlay
    local w=Read(overlay.GetWidth,overlay)
    local h=Read(overlay.GetHeight,overlay)
    if Public(w) and type(w)=="number" and w>0 then view.lastW=w else w=view.lastW or 100 end
    if Public(h) and type(h)=="number" and h>0 then view.lastH=h else h=view.lastH or 20 end
    return w,h
end

local PREVIEW_BANDS={"proj","melee","core","max"}

local function EnsureCastPreview(view)
    local base=GetLevel(view.blockClip)+28
    if not view.castPreview then
        local clip=view.blockClip
        local preview={}
        for _,key in ipairs(PREVIEW_BANDS) do
            local bar=NativeBar(clip)
            bar.edge=bar:CreateTexture(nil,"OVERLAY")
            bar.edge:Hide()
            bar.topLine=bar:CreateTexture(nil,"ARTWORK",nil,1)
            bar.topLine:Hide()
            bar:Hide()
            SetLevel(bar,base)
            local clampLower=NativeBar(clip)
            clampLower:SetAllPoints(clip)
            clampLower:Hide()
            SetLevel(clampLower,base+1)
            local clampLowerClip=CreateFrame("Frame",nil,clampLower)
            clampLowerClip:SetAllPoints(clampLower:GetStatusBarTexture())
            if type(clampLowerClip.SetClipsChildren)=="function" then clampLowerClip:SetClipsChildren(true) end
            local clampUpper=NativeBar(clampLowerClip)
            clampUpper:SetAllPoints(clampLower)
            clampUpper:SetReverseFill(true)
            local clampUpperClip=CreateFrame("Frame",nil,clampUpper)
            clampUpperClip:SetPoint("TOPLEFT",clampUpper,"TOPLEFT",0,0)
            clampUpperClip:SetPoint("BOTTOMRIGHT",clampUpper:GetStatusBarTexture(),"BOTTOMLEFT",0,0)
            if type(clampUpperClip.SetClipsChildren)=="function" then clampUpperClip:SetClipsChildren(true) end
            local clampEdge=clampUpperClip:CreateTexture(nil,"OVERLAY")
            clampEdge:Hide()
            bar.clampLower,bar.clampUpper,bar.clampEdge=clampLower,clampUpper,clampEdge
            preview[key]=bar
        end
        view.castPreview=preview
        view.castPreviewLevel=base
    elseif view.castPreviewLevel~=base then
        for _,key in ipairs(PREVIEW_BANDS) do
            local bar=view.castPreview[key]
            SetLevel(bar,base)
            if bar.clampLower then SetLevel(bar.clampLower,base+1) end
        end
        view.castPreviewLevel=base
    end
    return view.castPreview
end

HideCastPreview=function(view)
    local preview=view.castPreview
    if not preview then return end
    for _,key in ipairs(PREVIEW_BANDS) do
        local bar=preview[key]
        bar:SetValue(0)
        bar:ClearAllPoints()
        if bar.edge then bar.edge:Hide() end
        if bar.topLine then bar.topLine:Hide() end
        if bar.clampLower then bar.clampLower:Hide() end
        if bar.clampEdge then bar.clampEdge:Hide() end
        bar:Hide()
    end
end

local MIRROR_TEXT_KEYS={
    "RightText","LeftText","CenterText","TextString","text","Text",
    "healthBarText","HealthText","healthText","lifePercent","PercentText","percentText",
    "name","Name","unitName","UnitName",
}
local SUB_CONTAINER_KEYS={
    "HealthBarsContainer","healthBar","HealthBar",
    "TargetFrameContent","TargetFrameContentMain",
}

local function EffectiveScale(region)
    if not Accessible(region) then return end
    local s=Read(region.GetEffectiveScale,region)
    if type(s)=="number" and s>0 then return s end
    local parent=Read(region.GetParent,region)
    if Accessible(parent) then
        local ps=Read(parent.GetEffectiveScale,parent)
        if type(ps)=="number" and ps>0 then return ps end
    end
end

local function RectBox(frame)
    if type(frame.GetRect)~="function" then return end
    local ok,l,b,w,h=pcall(frame.GetRect,frame)
    if not (ok and Public(l) and Public(b) and Public(w) and Public(h)
        and type(l)=="number" and type(b)=="number" and type(w)=="number" and type(h)=="number") then
        return
    end
    local s=EffectiveScale(frame)
    if type(s)=="number" and s>0 then return l*s,b*s,w*s,h*s end
    return l,b,w,h
end

local function ReadPoint(obj,idx)
    if not Accessible(obj) or type(obj.GetPoint)~="function" then return end
    local ok,pt,relTo,relPt,ox,oy=pcall(obj.GetPoint,obj,idx)
    if not (ok and Public(pt) and type(pt)=="string") then return end
    if relTo==nil then relTo=Read(obj.GetParent,obj) end
    if relPt==nil then relPt=pt end
    if not (Public(relTo) and Public(relPt) and type(relPt)=="string") then return end
    return pt,relTo,relPt,ox,oy
end

local function TwoCornerBox(node)
    if not Container(node) or type(node.GetNumPoints)~="function" or type(node.GetPoint)~="function" then return end
    local n=Read(node.GetNumPoints,node)
    if type(n)~="number" or n~=2 then return end
    local pt1,rel1,rpt1,ox1,oy1=ReadPoint(node,1)
    local pt2,rel2,rpt2,ox2,oy2=ReadPoint(node,2)
    if not (pt1 and pt2 and rel1 and rel1==rel2 and pt1==rpt1 and pt2==rpt2) then return end
    local x1=(ox1==nil) and 0 or (Public(ox1) and type(ox1)=="number" and ox1 or nil)
    local y1=(oy1==nil) and 0 or (Public(oy1) and type(oy1)=="number" and oy1 or nil)
    local x2=(ox2==nil) and 0 or (Public(ox2) and type(ox2)=="number" and ox2 or nil)
    local y2=(oy2==nil) and 0 or (Public(oy2) and type(oy2)=="number" and oy2 or nil)
    if not (x1 and y1 and x2 and y2) then return end
    if pt1=="TOPLEFT" and pt2=="BOTTOMRIGHT" then return rel1,x1,y1,x2,y2 end
    if pt1=="BOTTOMRIGHT" and pt2=="TOPLEFT" then return rel1,x2,y2,x1,y1 end
    if pt1=="BOTTOMLEFT" and pt2=="TOPRIGHT" then return rel1,x1,y2,x2,y1 end
    if pt1=="TOPRIGHT" and pt2=="BOTTOMLEFT" then return rel1,x2,y1,x1,y2 end
end

local function PointBoxShift(relPt,xL,yT,xR,yB)
    local dx=relPt:find("LEFT",1,true) and xL or (relPt:find("RIGHT",1,true) and xR or (xL+xR)*.5)
    local dy=relPt:find("TOP",1,true) and yT or (relPt:find("BOTTOM",1,true) and yB or (yT+yB)*.5)
    return dx,dy
end

local function IsBarTargetRegion(relTo,bar,barParent)
    if not relTo then return false end
    if relTo==bar then return true end
    return barParent~=nil and relTo==barParent and (barParent.healthBar==bar or barParent.HealthBar==bar)
end

local function BarDirectInset(relTo,bar,barParent)
    if not relTo then return false end
    if relTo==bar then return true,0,0,0,0,nil end
    local bRel,bxL,byT,bxR,byB=TwoCornerBox(bar)
    if bRel and bRel==relTo then
        return true,-bxL,-byT,-bxR,-byB,EffectiveScale(bar)
    end
    if IsBarTargetRegion(relTo,bar,barParent) then return true,0,0,0,0,nil end
    if Container(relTo) then
        local bl,bb,bw,bh=RectBox(bar)
        local nl,nb,nw,nh=RectBox(relTo)
        if bw and bw>0 and bh and bh>0 and nw and nw>0 and nh and nh>0
            and math.abs(nl-bl)<=1 and math.abs(nb-bb)<=1 and math.abs(nw-bw)<=1 and math.abs(nh-bh)<=1 then
            return true,0,0,0,0,nil
        end
        if type(relTo.GetNumPoints)=="function" and Read(relTo.GetNumPoints,relTo)==1 then
            local mpt,mrel,mrpt,mox,moy=ReadPoint(relTo,1)
            local mx=(mox==nil) and 0 or (Public(mox) and type(mox)=="number" and mox or nil)
            local my=(moy==nil) and 0 or (Public(moy) and type(moy)=="number" and moy or nil)
            if mpt=="CENTER" and mrpt=="CENTER" and mrel==bar and mx and my and math.abs(mx)<=1 and math.abs(my)<=1 then
                local rw,rh=Read(relTo.GetWidth,relTo),Read(relTo.GetHeight,relTo)
                local barW,barH=Read(bar.GetWidth,bar),Read(bar.GetHeight,bar)
                if type(rw)=="number" and type(rh)=="number" and type(barW)=="number" and type(barH)=="number"
                    and rw>0 and rh>0 and barW>0 and barH>0
                    and math.abs(rw-barW)<=2 and math.abs(rh-barH)<=2 then
                    return true,0,0,0,0,nil
                end
            end
        end
    end
    return false
end

local function IsSameBoundsContainer(node,bar,barParent,depth)
    if BarDirectInset(node,bar,barParent) then return true end
    if (depth or 0)>=3 or not Container(node) then return false end
    local parentRel=TwoCornerBox(node)
    if parentRel and IsSameBoundsContainer(parentRel,bar,barParent,(depth or 0)+1) then
        return true
    end
    return false
end

local function IsAnchoredInsideBar(fs,bar,barParent,bh,depth)
    if (depth or 0)>=3 or type(fs.GetNumPoints)~="function" or type(fs.GetPoint)~="function" then return nil end
    local n=Read(fs.GetNumPoints,fs)
    if type(n)~="number" or n<=0 then return nil end
    local matched=false
    for i=1,n do
        local pt,relTo,relPt,_,oy=ReadPoint(fs,i)
        if pt and relTo and relPt then
            if IsSameBoundsContainer(relTo,bar,barParent,0) then
                if (pt:find("BOTTOM",1,true) and relPt:find("TOP",1,true))
                    or (pt:find("TOP",1,true) and relPt:find("BOTTOM",1,true))
                    or (Public(oy) and type(oy)=="number" and type(bh)=="number" and bh>0 and math.abs(oy)>bh*.75)
                    or (pt:find("LEFT",1,true) and not pt:find("RIGHT",1,true) and relPt:find("RIGHT",1,true))
                    or (pt:find("RIGHT",1,true) and not pt:find("LEFT",1,true) and relPt:find("LEFT",1,true)) then
                    return false
                end
                matched=true
            elseif Accessible(relTo) and Read(relTo.GetObjectType,relTo)=="FontString" then
                if IsAnchoredInsideBar(relTo,bar,barParent,bh,(depth or 0)+1)==true then
                    matched=true
                end
            end
        end
    end
    if matched then return true end
end

local function IsInsideBar(fs,bar,strictBounds,barParent)
    local bl,bb,bw,bh=RectBox(bar)
    local fl,fb,fw,fh=RectBox(fs)
    if bw and bw>0 and bh and bh>0 and fw and fw>0 and fh and fh>0 then
        local cy=fb+fh*.5
        local overlapX=math.min(bl+bw,fl+fw)-math.max(bl,fl)
        return overlapX>0 and cy>=bb-2 and cy<=bb+bh+2
    end
    local barH=(type(bh)=="number" and bh>0) and bh or Read(bar.GetHeight,bar)
    local anchored=IsAnchoredInsideBar(fs,bar,barParent,Public(barH) and barH or nil)
    if anchored~=nil then return anchored end
    return not strictBounds
end

local function HasHorizontalSpanAnchors(fs)
    if type(fs.GetNumPoints)~="function" or type(fs.GetPoint)~="function" then return false end
    local n=Read(fs.GetNumPoints,fs)
    if type(n)~="number" or n<2 then return false end
    local hasLeft,hasRight=false,false
    for i=1,n do
        local ok,pt=pcall(fs.GetPoint,fs,i)
        if ok and Public(pt) and type(pt)=="string" then
            if pt:find("LEFT",1,true) then hasLeft=true end
            if pt:find("RIGHT",1,true) then hasRight=true end
        end
    end
    return hasLeft and hasRight
end

local function AddFontStringSource(fs,bar,strictBounds,barParent,overlay,seen,sources)
    if not Accessible(fs) or seen[fs] or Read(fs.GetObjectType,fs)~="FontString" then return end
    local p=Read(fs.GetParent,fs)
    if p==overlay then return end
    if IsInsideBar(fs,bar,strictBounds,barParent) then
        seen[fs]=true
        sources[#sources+1]={fs=fs,strict=strictBounds}
    end
end

local function CollectBarFontStrings(view)
    local bar,overlay=view.anchor,view.overlay
    local seen,sources,visited={},{},{}
    local visitedCount=0
    view.mirrorSources,view.mirrorScanAt=sources,Now()
    if not Accessible(bar) then return sources end
    local barParent=Read(bar.GetParent,bar)
    if overlay then visited[overlay]=true end

    local function ScanNode(node,depth,insideBar)
        if depth>5 or visitedCount>=64 or not Container(node) or visited[node] then return end
        if node==UIParent or node==WorldFrame then return end
        visited[node]=true
        visitedCount=visitedCount+1
        local inBar=insideBar or (node==bar)
        local strict=not inBar
        for _,key in ipairs(MIRROR_TEXT_KEYS) do
            AddFontStringSource(node[key],bar,strict,barParent,overlay,seen,sources)
        end
        if type(node.GetRegions)=="function" then
            local res={pcall(node.GetRegions,node)}
            if res[1] then
                for i=2,#res do
                    AddFontStringSource(res[i],bar,strict,barParent,overlay,seen,sources)
                end
            end
        end
        for _,key in ipairs(SUB_CONTAINER_KEYS) do
            local sub=node[key]
            if Container(sub) and not visited[sub] then
                ScanNode(sub,depth+1,inBar)
            end
        end
        if type(node.GetChildren)=="function" then
            local kids={pcall(node.GetChildren,node)}
            if kids[1] then
                for i=2,#kids do
                    local child=kids[i]
                    if Container(child) and not visited[child] then
                        ScanNode(child,depth+1,inBar)
                    end
                end
            end
        end
    end

    ScanNode(bar,0,true)
    local cur=barParent
    for _=1,3 do
        if not Container(cur) or cur==UIParent or cur==WorldFrame then break end
        ScanNode(cur,0,false)
        cur=Read(cur.GetParent,cur)
    end
    if view==nameplateView and Container(plate) then
        if Container(plate.UnitFrame) then ScanNode(plate.UnitFrame,0,false) end
        if (Plater or Accessible(plate.PlaterAnchorFrame)) and Container(plate.unitFrame) then
            ScanNode(plate.unitFrame,0,false)
        end
        ScanNode(plate,0,false)
    end
    return sources
end

local function Round2(v)
    return math.floor(v*100+.5)/100
end

local function IsEmptyOrHiddenFontString(region)
    if not Accessible(region) or Read(region.GetObjectType,region)~="FontString" then return false end
    local vis=Read(region.IsVisible,region)
    if vis==nil then vis=Read(region.IsShown,region) end
    if vis==false then return true end
    local effAlpha=Read(region.GetEffectiveAlpha,region)
    if type(effAlpha)=="number" and effAlpha<=0 then return true end
    local alpha=Read(region.GetAlpha,region)
    if type(alpha)=="number" and alpha<=0 then return true end
    local okText,rawText=pcall(region.GetText,region)
    if not okText or rawText==nil then return true end
    if Public(rawText) then return type(rawText)~="string" or rawText=="" end
    return false
end

local function ResolveAnchorTarget(pt,relTo,relPt,ox,oy,curScale,dstScale,bar,barParent,mirrorBySrc,depth)
    local scale=(type(dstScale)=="number" and dstScale>0) and dstScale or 1
    local cScale=(type(curScale)=="number" and curScale>0) and curScale or scale
    if ox~=nil and (not Public(ox) or type(ox)~="number") then return end
    if oy~=nil and (not Public(oy) or type(oy)~="number") then return end
    local sx=(ox or 0)*cScale/scale
    local sy=(oy or 0)*cScale/scale
    if mirrorBySrc and mirrorBySrc[relTo] then
        return {pt,mirrorBySrc[relTo],relPt,Round2(sx),Round2(sy)}
    end
    local direct,ixL,iyT,ixR,iyB,boxScale=BarDirectInset(relTo,bar,barParent)
    if direct then
        local bScale=(type(boxScale)=="number" and boxScale>0) and boxScale or cScale
        local dx,dy=PointBoxShift(relPt,ixL,iyT,ixR,iyB)
        return {pt,nil,relPt,Round2(sx+dx*bScale/scale),Round2(sy+dy*bScale/scale)}
    end
    if (depth or 0)<4 and Container(relTo) then
        local parentRel,xL,yT,xR,yB=TwoCornerBox(relTo)
        if parentRel then
            local rScale=EffectiveScale(relTo) or cScale
            local dx,dy=PointBoxShift(relPt,xL,yT,xR,yB)
            return ResolveAnchorTarget(pt,parentRel,relPt,sx+dx*rScale/scale,sy+dy*rScale/scale,scale,scale,bar,barParent,mirrorBySrc,(depth or 0)+1)
        end
        if type(relTo.GetNumPoints)=="function" and type(relTo.GetPoint)=="function" then
            local rn=Read(relTo.GetNumPoints,relTo)
            if type(rn)=="number" and rn==1 then
                local mpt,mrelTo,mrelPt,mox,moy=ReadPoint(relTo,1)
                if mpt and mrelTo and mrelPt
                    and (mox==nil or (Public(mox) and type(mox)=="number"))
                    and (moy==nil or (Public(moy) and type(moy)=="number"))
                    and (mpt==relPt or IsEmptyOrHiddenFontString(relTo)) then
                    local rScale=EffectiveScale(relTo) or cScale
                    local compX=sx+(mox or 0)*rScale/scale
                    local compY=sy+(moy or 0)*rScale/scale
                    return ResolveAnchorTarget(pt,mrelTo,mrelPt,compX,compY,scale,scale,bar,barParent,mirrorBySrc,(depth or 0)+1)
                end
            end
        end
    end
end

local function BuildBarAnchorPoints(src,bar,barParent,srcScale,dstScale,mirrorBySrc)
    if type(src.GetNumPoints)~="function" or type(src.GetPoint)~="function" then return end
    local n=Read(src.GetNumPoints,src)
    if type(n)~="number" or n<=0 then return end
    local list={}
    for i=1,n do
        local pt,relTo,relPt,ox,oy=ReadPoint(src,i)
        if not (pt and relTo and relPt) then return end
        local resolved=ResolveAnchorTarget(pt,relTo,relPt,ox,oy,srcScale,dstScale,bar,barParent,mirrorBySrc,0)
        if not resolved then return end
        list[#list+1]=resolved
    end
    if #list==n then return list end
end

local function IsNativeBlizzardNamePlateBar(view,bar)
    if view~=nameplateView or not Container(plate) then return false end
    if Container(plate.unitFrame) and plate.unitFrame.healthBar==bar then return false end
    if plate.PlaterAnchorFrame==bar then return false end
    return true
end

-- WoW Forever 1.60.1 marks both GetRect() and GetPoint() secret on native
-- Blizzard enemy nameplate regions. When both are unreadable on Blizzard's
-- NamePlateHealthBarTemplate FontStrings (bar.Text / bar.RightText / bar.LeftText),
-- apply Blizzard_NamePlates.xml's exact anchor contract strictly inside textMirror.
local function BlizzardNamePlateTextPoints(view,src,bar,ratio,mirrorBySrc)
    if not IsNativeBlizzardNamePlateBar(view,bar) then return end
    if Read(src.GetParent,src)~=bar then return end
    if Read(src.GetNumPoints,src)~=1 or ReadPoint(src,1)~=nil then return end
    local r=(type(ratio)=="number" and ratio>0) and ratio or 1
    local ox=Round2(-5*r)
    if src==bar.RightText or src==bar.Text or src==bar.TextString then
        return {{"RIGHT",nil,"RIGHT",ox,0}}
    end
    if src==bar.LeftText then
        local rt=bar.RightText
        if rt and mirrorBySrc and mirrorBySrc[rt] then
            return {{"RIGHT",mirrorBySrc[rt],"LEFT",0,0}}
        end
        if not rt or IsEmptyOrHiddenFontString(rt) then
            return {{"RIGHT",nil,"RIGHT",ox,0}}
        end
    end
end

local function AnchorEdge(src,jh)
    if jh=="RIGHT" then return "RIGHT" end
    if jh=="LEFT" then return "LEFT" end
    if type(src.GetNumPoints)=="function" and type(src.GetPoint)=="function" then
        local n=Read(src.GetNumPoints,src)
        if type(n)=="number" and n==1 then
            local pt=ReadPoint(src,1)
            if pt then
                if pt:find("RIGHT",1,true) and not pt:find("LEFT",1,true) then return "RIGHT" end
                if pt:find("LEFT",1,true) and not pt:find("RIGHT",1,true) then return "LEFT" end
            end
        end
    end
    return "CENTER"
end

SyncTextMirror=function(view)
    if not view.textMirror or not view.textMirror:IsShown() then return end
    local pool=view.textMirror.pool
    if not view.anchor then
        ClearTextMirror(view)
        return
    end
    local now=Now()
    if not view.mirrorSources or not view.mirrorScanAt or (now>0 and now-view.mirrorScanAt>=0.25) then
        CollectBarFontStrings(view)
    end
    local barParent=Read(view.anchor.GetParent,view.anchor)
    local dstScale=EffectiveScale(view.textMirror)
    local dstAlpha=Read(view.textMirror.GetEffectiveAlpha,view.textMirror)
    local bl,bb,bw,bh=RectBox(view.anchor)
    local sources=view.mirrorSources
    local count=#sources
    local active=view._mActive; if not active then active={}; view._mActive=active else for i=#active,1,-1 do active[i]=nil end end
    local dstIndex=view._mDstIndex; if not dstIndex then dstIndex={}; view._mDstIndex=dstIndex else for k in pairs(dstIndex) do dstIndex[k]=nil end end
    local mirrorBySrc=view._mBySrc; if not mirrorBySrc then mirrorBySrc={}; view._mBySrc=mirrorBySrc else for k in pairs(mirrorBySrc) do mirrorBySrc[k]=nil end end
    local itemPool=view._mItems; if not itemPool then itemPool={}; view._mItems=itemPool end
    for i=1,count do
        local entry=sources[i]
        local src,strictBounds=entry.fs,entry.strict
        local dst=pool[i]
        if not dst then
            dst=view.textMirror:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            pool[i]=dst
        end
        dstIndex[dst]=i
        local vis=Read(src.IsVisible,src)
        if vis==nil then vis=Read(src.IsShown,src) end
        local alpha=Read(src.GetAlpha,src)
        local effAlpha=Read(src.GetEffectiveAlpha,src)
        local okText,rawText=pcall(src.GetText,src)
        if not Accessible(src) or vis==false
            or (type(effAlpha)=="number" and effAlpha<=0)
            or (type(alpha)=="number" and alpha<=0)
            or not okText or rawText==nil
            or (Public(rawText) and (type(rawText)~="string" or rawText==""))
            or not IsInsideBar(src,view.anchor,strictBounds,barParent) then
            dst:ClearAllPoints()
            dst:Hide()
            dst.posKey=nil
        else
            local srcScale=EffectiveScale(src)
            local ratio=(type(srcScale)=="number" and srcScale>0 and type(dstScale)=="number" and dstScale>0) and (srcScale/dstScale) or 1
            local okFont,f,s,fl=pcall(src.GetFont,src)
            if okFont and Public(f) and type(f)=="string" and f~="" and Public(s) and type(s)=="number" and s>0 then
                local flags=(Public(fl) and type(fl)=="string") and fl or ""
                local scaledS=s*ratio
                if scaledS>0 and (dst.f~=f or dst.s~=scaledS or dst.fl~=flags) then
                    dst:SetFont(f,scaledS,flags)
                    dst.f,dst.s,dst.fl=f,scaledS,flags
                end
            end
            local jh=Read(src.GetJustifyH,src) or "CENTER"
            local jv=Read(src.GetJustifyV,src) or "MIDDLE"
            if dst.jh~=jh then dst:SetJustifyH(jh);dst.jh=jh end
            if dst.jv~=jv and type(dst.SetJustifyV)=="function" then dst:SetJustifyV(jv);dst.jv=jv end
            local canWrap=(type(src.CanWordWrap)=="function" and Read(src.CanWordWrap,src))==true
            if dst.wrap~=canWrap then dst:SetWordWrap(canWrap);dst.wrap=canWrap end
            if type(src.GetMaxLines)=="function" and type(dst.SetMaxLines)=="function" then
                local ml=Read(src.GetMaxLines,src)
                if type(ml)=="number" and ml>=0 and dst.ml~=ml then
                    pcall(dst.SetMaxLines,dst,ml)
                    dst.ml=ml
                end
            end
            local idx=#active+1
            local slot=itemPool[idx]
            if not slot then slot={}; itemPool[idx]=slot end
            slot.src,slot.dst,slot.rawText=src,dst,rawText
            slot.alpha,slot.effAlpha=alpha,effAlpha
            slot.srcScale,slot.ratio=srcScale,ratio
            slot.anchorPt=AnchorEdge(src,jh)
            slot.constrained=(Read(src.IsTruncated,src)==true) or HasHorizontalSpanAnchors(src)
            slot.resolved=false
            active[idx]=slot
        end
    end
    for j=count+1,#pool do
        local dst=pool[j]
        dst:ClearAllPoints()
        dst:Hide()
        dst.posKey=nil
    end
    for pass=1,3 do
        local progressed=false
        for _,item in ipairs(active) do
            if not item.resolved then
                local src,dst=item.src,item.dst
                local positioned=false
                if pass==1 then
                    local fl,fb,fw,fh=RectBox(src)
                    if bw and bw>0 and bh and bh>0 and fw and fw>0 and fh and fh>0 then
                        local scale=(type(dstScale)=="number" and dstScale>0) and dstScale or 1
                        if item.constrained then
                            local xL,yB=Round2((fl-bl)/scale),Round2((fb-bb)/scale)
                            local xR,yT=Round2((fl+fw-bl)/scale),Round2((fb+fh-bb)/scale)
                            local posKey="B:"..xL..":"..yB..":"..xR..":"..yT
                            if dst.posKey~=posKey then
                                dst:ClearAllPoints()
                                dst:SetPoint("BOTTOMLEFT",view.textMirror,"BOTTOMLEFT",xL,yB)
                                dst:SetPoint("TOPRIGHT",view.textMirror,"BOTTOMLEFT",xR,yT)
                                dst.posKey=posKey
                            end
                        else
                            local ap=item.anchorPt
                            local refX=(ap=="RIGHT" and (fl+fw)) or (ap=="LEFT" and fl) or (fl+fw*.5)
                            local px,py=Round2((refX-bl)/scale),Round2((fb+fh*.5-bb)/scale)
                            local posKey=ap..":"..px..":"..py
                            if dst.posKey~=posKey then
                                dst:ClearAllPoints()
                                if type(dst.SetWidth)=="function" then dst:SetWidth(0) end
                                dst:SetPoint(ap,view.textMirror,"BOTTOMLEFT",px,py)
                                dst.posKey=posKey
                            end
                        end
                        positioned=true
                    end
                end
                if not positioned then
                    local pts=BuildBarAnchorPoints(src,view.anchor,barParent,item.srcScale,dstScale,mirrorBySrc)
                    local prefix="A"
                    if not pts then
                        pts=BlizzardNamePlateTextPoints(view,src,view.anchor,item.ratio,mirrorBySrc)
                        prefix="T"
                    end
                    if pts then
                        local posKey=prefix
                        for _,p in ipairs(pts) do
                            local tok=p[2] and ("S"..(dstIndex[p[2]] or 0)) or "M"
                            posKey=posKey..";"..p[1]..":"..tok..":"..p[3]..":"..p[4]..":"..p[5]
                        end
                        if not item.constrained then posKey=posKey..":U" end
                        if dst.posKey~=posKey then
                            dst:ClearAllPoints()
                            if not item.constrained and type(dst.SetWidth)=="function" then dst:SetWidth(0) end
                            for _,p in ipairs(pts) do
                                dst:SetPoint(p[1],p[2] or view.textMirror,p[3],p[4],p[5])
                            end
                            dst.posKey=posKey
                        end
                        positioned=true
                    end
                end
                if positioned then
                    local okCol,cr,cg,cb,ca=pcall(src.GetTextColor,src)
                    if okCol and cr~=nil and cg~=nil and cb~=nil and (not Public(cr) or type(cr)=="number") then
                        local aCol=(ca==nil or (Public(ca) and type(ca)~="number")) and 1 or ca
                        if Public(cr) and Public(cg) and Public(cb) and Public(aCol) then
                            if dst.cr~=cr or dst.cg~=cg or dst.cb~=cb or dst.ca~=aCol then
                                pcall(dst.SetTextColor,dst,cr,cg,cb,aCol)
                                dst.cr,dst.cg,dst.cb,dst.ca=cr,cg,cb,aCol
                            end
                        else
                            dst.cr=nil
                            pcall(dst.SetTextColor,dst,cr,cg,cb,aCol)
                        end
                    end
                    local okShd,sr,sg,sb,sa=pcall(src.GetShadowColor,src)
                    if okShd and Public(sr) and Public(sg) and Public(sb) and type(sr)=="number" and type(dst.SetShadowColor)=="function" then
                        local aShd=(Public(sa) and type(sa)=="number") and sa or 1
                        if dst.sr~=sr or dst.sg~=sg or dst.sb~=sb or dst.sa~=aShd then
                            dst:SetShadowColor(sr,sg,sb,aShd)
                            dst.sr,dst.sg,dst.sb,dst.sa=sr,sg,sb,aShd
                        end
                    end
                    local okOff,sx,sy=pcall(src.GetShadowOffset,src)
                    if okOff and Public(sx) and Public(sy) and type(sx)=="number" and type(dst.SetShadowOffset)=="function" then
                        local scaledSx,scaledSy=sx*item.ratio,sy*item.ratio
                        if dst.sx~=scaledSx or dst.sy~=scaledSy then
                            dst:SetShadowOffset(scaledSx,scaledSy)
                            dst.sx,dst.sy=scaledSx,scaledSy
                        end
                    end
                    if type(dst.SetAlpha)=="function" then
                        local targetAlpha
                        if type(item.effAlpha)=="number" and type(dstAlpha)=="number" and dstAlpha>0 then
                            targetAlpha=Clamp(item.effAlpha/dstAlpha,0,1)
                        elseif type(item.alpha)=="number" then
                            targetAlpha=item.alpha
                        end
                        if targetAlpha and dst.lastAlpha~=targetAlpha then
                            dst:SetAlpha(targetAlpha)
                            dst.lastAlpha=targetAlpha
                        end
                    end
                    if pcall(dst.SetText,dst,item.rawText) then
                        dst:Show()
                        mirrorBySrc[src]=dst
                    else
                        dst:ClearAllPoints();dst:Hide();dst.posKey=nil
                    end
                    item.resolved=true
                    progressed=true
                end
            end
        end
        if not progressed then break end
    end
    for _,item in ipairs(active) do
        if not item.resolved then
            item.dst:ClearAllPoints()
            item.dst:Hide()
            item.dst.posKey=nil
        end
    end
end

function K.DebugMirror()
    local view=nameplateView
    local out=DEFAULT_CHAT_FRAME
    local function Say(msg)
        if out and type(out.AddMessage)=="function" then out:AddMessage("|cffff7a45KillConfirmed:|r "..msg) end
    end
    if not view or not view.anchor then
        Say("No active nameplate health bar bound.")
        return
    end
    if view.textMirror and view.textMirror:IsShown() then SyncTextMirror(view) end
    local bar=view.anchor
    local barParent=Read(bar.GetParent,bar)
    local _,_,bw,bh=RectBox(bar)
    Say(("Mirror diag: barRect=%s sources=%d"):format((bw and bh) and (Round2(bw).."x"..Round2(bh)) or "secret",#(view.mirrorSources or {})))
    for i,entry in ipairs(view.mirrorSources or {}) do
        local src=entry.fs
        local p=Read(src.GetParent,src)
        local pTag=(p==bar and "bar") or (p==barParent and "barParent") or (Accessible(p) and (Read(p.GetObjectType,p) or "frame") or "nil")
        local jh=Read(src.GetJustifyH,src) or "?"
        local _,_,fw,fh=RectBox(src)
        local n=Read(src.GetNumPoints,src)
        local pts={}
        if type(n)=="number" then
            for k=1,math.min(n,3) do
                local pt,relTo,relPt,ox,oy=ReadPoint(src,k)
                if pt then
                    local rTag=(relTo==bar and "bar") or (relTo==barParent and "barParent") or (Accessible(relTo) and (Read(relTo.GetObjectType,relTo) or "obj") or "nil")
                    local oxs=ox==nil and "0" or (Public(ox) and tostring(Round2(ox)) or "secret")
                    local oys=oy==nil and "0" or (Public(oy) and tostring(Round2(oy)) or "secret")
                    pts[#pts+1]=("%s->%s:%s(%s,%s)"):format(pt,rTag,relPt or "?",oxs,oys)
                else
                    pts[#pts+1]="secret"
                end
            end
        end
        local keyTag=(src==bar.RightText and "RightText") or (src==bar.LeftText and "LeftText")
            or (src==bar.Text and "Text") or (src==bar.TextString and "TextString") or "?"
        local vis=Read(src.IsVisible,src)
        if vis==nil then vis=Read(src.IsShown,src) end
        local okTxt,rawTxt=pcall(src.GetText,src)
        local txtTag=(not okTxt or rawTxt==nil) and "nil"
            or (not Public(rawTxt) and "secret")
            or ((type(rawTxt)=="string" and rawTxt~="") and "pub" or "empty")
        local dst=view.textMirror and view.textMirror.pool and view.textMirror.pool[i]
        local state=(dst and dst:IsShown() and (dst.posKey or "shown")) or "HIDDEN"
        Say(("#%d k=%s p=%s vis=%s txt=%s strict=%s jh=%s rect=%s n=%s [%s] -> %s"):format(
            i,keyTag,pTag,tostring(vis),txtTag,tostring(entry.strict),jh,(fw and fh) and "pub" or "secret",tostring(n),table.concat(pts,", "),state))
    end
end

local FLIGHT_GRACE,FLIGHT_TIMEOUT,MAX_IN_FLIGHT=0.03,2.2,8
local castingSpellID,completedCastID
local autoAttacking=false
local sentCasts,inFlight,flightTimerToken={},{},0

local function SyncAutoAttack()
    if type(IsCurrentSpell)=="function" then
        autoAttacking=Read(IsCurrentSpell,6603)==true
    else
        autoAttacking=false
    end
end
SyncAutoAttack()

local function IsPlayerCasting()
    if type(UnitCastingInfo)=="function" then
        local ok,n,_,_,_,_,_,cid=pcall(UnitCastingInfo,"player")
        if ok and Public(n) and type(n)=="string" and n~="" then
            if not (completedCastID and Public(cid) and cid==completedCastID) then return true end
        end
    end
    if type(UnitChannelInfo)=="function" then
        local ok,n=pcall(UnitChannelInfo,"player")
        if ok and Public(n) and type(n)=="string" and n~="" then return true end
    end
    return false
end
local impactEvents={
    WOUND=true,RESIST=true,IMMUNE=true,ABSORB=true,BLOCK=true,
    MISS=true,DODGE=true,PARRY=true,EVADE=true,DEFLECT=true,REFLECT=true,
}
local UpdateMarkers

Now=function()
    return type(GetTime)=="function" and GetTime() or 0
end

local function SchoolsOverlap(a,b)
    if a==0 or b==0 or a==b then return true end
    for _,bitVal in ipairs({1,2,4,8,16,32,64}) do
        if math.floor(a/bitVal)%2==1 and math.floor(b/bitVal)%2==1 then return true end
    end
    return false
end

local function ClearInFlight()
    inFlight={}
    flightTimerToken=flightTimerToken+1
end

local function PruneInFlight()
    local now=Now()
    if now<=0 then return false end
    local removed=false
    for i=#inFlight,1,-1 do
        local exp=inFlight[i].expires
        if exp and exp>0 and now>=exp then
            table.remove(inFlight,i)
            removed=true
        end
    end
    return removed
end

local function ScheduleFlightExpiry()
    if #inFlight==0 or not (C_Timer and C_Timer.After) then return end
    local soonest
    for _,item in ipairs(inFlight) do
        if not soonest or item.expires<soonest then soonest=item.expires end
    end
    flightTimerToken=flightTimerToken+1
    local token=flightTimerToken
    C_Timer.After(math.max(0.05,soonest-Now()),function()
        if token~=flightTimerToken then return end
        if PruneInFlight() and UpdateMarkers then UpdateMarkers() end
        if #inFlight>0 then ScheduleFlightExpiry() end
    end)
end

local function TrackProjectileLaunch(castGUID,spellID)
    local sent
    if Public(castGUID) and type(castGUID)=="string" and sentCasts[castGUID] then
        sent=sentCasts[castGUID]
        sentCasts[castGUID]=nil
    end
    spellID=(Public(spellID) and spellID) or (sent and sent.spellID)
    if not K.db or not K.db.enabled or K.db.mode~="blocks" or not (K.db.v2 and K.db.v2.castPreview==true and K.db.v2.showProjectiles==true) then return end
    if not nameplateView.anchor and not targetView.anchor then return end
    if sent and sent.targetName and sent.targetName~="" then
        local tName=Read(UnitName,"target")
        if tName and tName~="" and sent.targetName~=tName then return end
    end
    if not (K.IsProjectileSpell and K.IsProjectileSpell(spellID)) then return end
    local row=K.GetDamageRowBySpellID and K.GetDamageRowBySpellID(spellID)
    if not row or not row.minimum or row.minimum<=0 then return end
    local now=Now()
    if #inFlight>=MAX_IN_FLIGHT then table.remove(inFlight,1) end
    inFlight[#inFlight+1]={
        lo=row.minimum,
        hi=math.max(row.minimum,row.maximum or row.minimum),
        school=row.school or 0,
        at=now,
        expires=now+FLIGHT_TIMEOUT,
    }
    ScheduleFlightExpiry()
end

local function ConsumeProjectileImpact(combatEvent,school)
    PruneInFlight()
    if #inFlight==0 then return false end
    if Public(combatEvent) and type(combatEvent)=="string" and not impactEvents[combatEvent] then return false end
    local hitSchool=(Public(school) and type(school)=="number" and school>=1 and school<=127) and school or 0
    local now=Now()
    for i=1,#inFlight do
        local item=inFlight[i]
        if (now<=0 or now-item.at>=FLIGHT_GRACE) and SchoolsOverlap(item.school,hitSchool) then
            table.remove(inFlight,i)
            if #inFlight>0 then ScheduleFlightExpiry() end
            return true
        end
    end
    return false
end

local function ReadActiveCast(hintSpellID)
    if not K.db or K.db.mode~="blocks" or not (K.db.v2 and K.db.v2.castPreview) then return nil end
    local name,spellID
    if type(UnitCastingInfo)=="function" then
        local ok,n,_,_,_,_,_,cid,_,sid=pcall(UnitCastingInfo,"player")
        if ok and Public(n) and type(n)=="string" and n~="" then
            if not (completedCastID and Public(cid) and cid==completedCastID) then
                name=n
                spellID=Public(sid) and sid or hintSpellID
            end
        end
    end
    if not name and type(UnitChannelInfo)=="function" then
        local ok,n,_,_,_,_,_,_,sid=pcall(UnitChannelInfo,"player")
        if ok and Public(n) and type(n)=="string" and n~="" then
            name=n
            spellID=Public(sid) and sid or hintSpellID
        end
    end
    if not name then return nil end
    if type(K.GetDamageRowBySpellID)=="function" then
        return K.GetDamageRowBySpellID(spellID or hintSpellID,name)
    end
end

local function ActiveIncomingPreview()
    local v2=K.db and K.db.v2
    if not v2 or not v2.castPreview then return nil end
    PruneInFlight()
    local projLo,projHi,meleeLo,meleeHi,castLo,castHi=0,0,0,0,0,0
    local active=ReadActiveCast(castingSpellID)
    if active and active.minimum and active.minimum>0 then
        castLo=active.minimum
        castHi=math.max(active.minimum,active.maximum or active.minimum)
    end
    if v2.showProjectiles==true then
        for _,item in ipairs(inFlight) do
            projLo=projLo+item.lo
            projHi=projHi+item.hi
        end
    elseif #inFlight>0 then
        ClearInFlight()
    end
    if v2.showMelee==true and autoAttacking and castLo<=0 and not IsPlayerCasting()
        and type(K.GetWeaponDamage)=="function" then
        local lo,hi=K.GetWeaponDamage(false)
        if lo and hi and lo>0 then
            meleeLo=math.floor(lo+.5)
            meleeHi=math.max(meleeLo,math.floor(hi+.5))
        end
    end
    if projLo<=0 and meleeLo<=0 and castLo<=0 then return nil end
    return projLo,projHi,meleeLo,meleeHi,castLo,castHi
end

local function AnchorCastBand(bar,prevTex,isFirst,w,h,vertical,reverse)
    bar:ClearAllPoints()
    bar:SetWidth(w)
    bar:SetHeight(h)
    bar:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
    bar:SetReverseFill(not reverse)
    if vertical then
        if reverse then
            local pt=isFirst and "BOTTOMLEFT" or "TOPLEFT"
            bar:SetPoint("BOTTOMLEFT",prevTex,pt,0,0)
        else
            local pt=isFirst and "TOPLEFT" or "BOTTOMLEFT"
            bar:SetPoint("TOPLEFT",prevTex,pt,0,0)
        end
    else
        if reverse then
            local pt=isFirst and "TOPLEFT" or "TOPRIGHT"
            bar:SetPoint("TOPLEFT",prevTex,pt,0,0)
        else
            local pt=isFirst and "TOPRIGHT" or "TOPLEFT"
            bar:SetPoint("TOPRIGHT",prevTex,pt,0,0)
        end
    end
end

local function PaintCastPreview(view,hp,cap,projLo,projHi,meleeLo,meleeHi,castLo,castHi)
    local v2=K.db.v2
    projLo,meleeLo,castLo=projLo or 0,meleeLo or 0,castLo or 0
    if (projLo<=0 and meleeLo<=0 and castLo<=0) or not v2.castPreview then HideCastPreview(view);return 0,nil end
    projHi=projLo>0 and math.max(projLo,projHi or projLo) or 0
    meleeHi=meleeLo>0 and math.max(meleeLo,meleeHi or meleeLo) or 0
    castHi=castLo>0 and math.max(castLo,castHi or castLo) or 0
    local offset=Clamp(v2.minOffset or 0,-100,100)
    local projSplit=projLo>0 and Clamp(math.floor(projLo*(1+offset/100)+.5),0,projHi) or 0
    local meleeSplit=meleeLo>0 and Clamp(math.floor(meleeLo*(1+offset/100)+.5),0,meleeHi) or 0
    local castSplit=castLo>0 and Clamp(math.floor(castLo*(1+offset/100)+.5),0,castHi) or 0
    local maxSpread=(projLo>0 and math.max(0,projHi-projSplit) or 0)
        +(meleeLo>0 and math.max(0,meleeHi-meleeSplit) or 0)
        +(castLo>0 and math.max(0,castHi-castSplit) or 0)
    local widths={
        proj=v2.showProjectiles==true and projSplit or 0,
        melee=v2.showMelee==true and meleeSplit or 0,
        core=castSplit,
        max=v2.showMax and maxSpread or 0,
    }
    local colors={
        proj={RGBA(v2.projColor,v2.projAlpha)},
        melee={RGBA(v2.meleeColor,v2.meleeAlpha)},
        core={RGBA(v2.coreColor,v2.coreAlpha)},
        max={RGBA(v2.maxColor,v2.maxAlpha)},
    }
    local edgeShown={
        proj=v2.showProjectiles==true and v2.projEdgeLine==true and castLo<=0 and meleeLo<=0,
        melee=v2.showMelee==true and v2.meleeEdgeLine==true and castLo<=0,
        core=v2.edgeLine==true,
        max=(castLo>0 and v2.edgeLine==true)
            or (castLo<=0 and meleeLo>0 and v2.showMelee==true and v2.meleeEdgeLine==true)
            or (castLo<=0 and meleeLo<=0 and projLo>0 and v2.showProjectiles==true and v2.projEdgeLine==true),
    }
    local clampEdgeShown={
        proj=edgeShown.proj
            or (castLo>0 and v2.showProjectiles==true and v2.edgeLine==true)
            or (castLo<=0 and meleeLo>0 and v2.showProjectiles==true and v2.meleeEdgeLine==true),
        melee=edgeShown.melee,
        core=edgeShown.core,
        max=edgeShown.max,
    }
    local preview=EnsureCastPreview(view)
    local w,h=BarGeometry(view)
    local vertical,reverse,edgeW=view.vertical,view.reverse,v2.edgeThickness or 1
    local barTex=view.bar and Read(view.bar.GetStatusBarTexture,view.bar)
    local prevTex=(Container(barTex) and Read(barTex.IsShown,barTex)~=false) and barTex or view.hpTrack:GetStatusBarTexture()
    local isFirst,incomingReach=true,0
    for _,key in ipairs(PREVIEW_BANDS) do
        local bar=preview[key]
        local bandW=widths[key]
        if bandW>0 and prevTex then
            local prevReach,cumReach=incomingReach,incomingReach+bandW
            AnchorCastBand(bar,prevTex,isFirst,w,h,vertical,reverse)
            local r,g,b,a=unpack(colors[key])
            local fillTex=bar:GetStatusBarTexture()
            ApplyFillGradient(fillTex,r,g,b,a,vertical,v2.gradient,true,bar)
            bar:SetMinMaxValues(0,cap)
            bar:SetValue(bandW)
            if bar.topLine and fillTex then
                if bar.topVertical~=vertical then
                    AnchorTopLine(bar.topLine,fillTex,vertical)
                    bar.topVertical=vertical
                end
                bar.topLine:SetColorTexture(1,1,1,math.min(0.28,0.24*a))
                if v2.gradient==true then bar.topLine:Show() else bar.topLine:Hide() end
            end
            if bar.edge then
                if bar.edgeVertical~=vertical or bar.edgeReverse~=reverse or bar.edgeThickness~=edgeW then
                    AnchorEdgeLine(bar.edge,fillTex,vertical,not reverse,edgeW)
                    bar.edgeVertical,bar.edgeReverse,bar.edgeThickness=vertical,reverse,edgeW
                end
                bar.edge:SetColorTexture(r,g,b,math.min(1,a+0.35))
                if edgeShown[key] then bar.edge:Show() else bar.edge:Hide() end
            end
            if bar.clampLower and bar.clampUpper and bar.clampEdge then
                if clampEdgeShown[key] then
                    if bar.clampVertical~=vertical or bar.clampReverse~=reverse or bar.clampThickness~=edgeW then
                        AnchorEdgeLine(bar.clampEdge,view.blockClip,vertical,not reverse,edgeW)
                        bar.clampVertical,bar.clampReverse,bar.clampThickness=vertical,reverse,edgeW
                    end
                    bar.clampEdge:SetColorTexture(r,g,b,math.min(1,a+0.35))
                    bar.clampEdge:Show()
                    if prevReach>0 then
                        bar.clampLower:SetMinMaxValues(prevReach,prevReach+1)
                        bar.clampLower:SetValue(hp)
                    else
                        bar.clampLower:SetMinMaxValues(0,1)
                        bar.clampLower:SetValue(1)
                    end
                    local hiLo=math.max(0,cumReach-1)
                    if hiLo>=cumReach then hiLo=cumReach-1 end
                    bar.clampUpper:SetMinMaxValues(hiLo,cumReach)
                    bar.clampUpper:SetValue(hp)
                    bar.clampLower:Show()
                else
                    bar.clampEdge:Hide()
                    bar.clampLower:Hide()
                end
            end
            bar:Show()
            prevTex=fillTex
            incomingReach=cumReach
            isFirst=false
        else
            bar:SetValue(0)
            bar:ClearAllPoints()
            if bar.topLine then bar.topLine:Hide() end
            if bar.edge then bar.edge:Hide() end
            if bar.clampLower then bar.clampLower:Hide() end
            if bar.clampEdge then bar.clampEdge:Hide() end
            bar:Hide()
        end
    end
    if incomingReach>0 and not isFirst then return incomingReach,prevTex end
    return 0,nil
end

local function PaintBlockSlot(view,slot,spell,rows,lane,hp,cap,points,rc,ra,wc,wa,v2,levelOffset,incomingReach,lastIncomingTex,trimTex,trimAmt)
    local pool=view.blockMarkers[slot]
    local slotLevel=levelOffset==2 and 14 or 1
    local blockBase=GetLevel(view.blockClip)+slotLevel
    local labelBase=GetLevel(view.blockLabels)+slotLevel
    local w,h=BarGeometry(view)
    local shownAmount,shownTex
    for index=0,5 do
        local row=rows and rows[index]
        local amount=row and row[K.db.estimate]
        local marker=pool[index]
        if amount and (index==0 or not Public(points) or points==index) then
            if not marker then marker=NewBlockMarker(view);pool[index]=marker end
            marker.spell=spell
            SetLevel(marker.scale,blockBase)
            SetLevel(marker.labelWrap,labelBase)
            marker.scale:SetMinMaxValues(0,cap)
            marker.scale:SetValue(amount)
            StyleBlockMarker(view,marker,amount,lane,rc,ra,wc,wa,v2,trimTex,trimAmt)
            marker.waitGate:SetValue(hp)
            marker.readyGate:SetValue(hp)
            if incomingReach and incomingReach>0 and lastIncomingTex then
                local pushThreshold=amount+incomingReach
                local pushLo=math.max(0,pushThreshold-1)
                marker.unpushGate:SetMinMaxValues(pushLo,pushThreshold)
                marker.unpushGate:SetValue(hp)
                marker.unpushLblGate:SetMinMaxValues(pushLo,pushThreshold)
                marker.unpushLblGate:SetValue(hp)
                EnsurePushedMarker(view,marker)
                SetLevel(marker.pushScale,blockBase)
                SetLevel(marker.pushLabelWrap,labelBase)
                AnchorCastBand(marker.pushScale,lastIncomingTex,false,w,h,view.vertical,view.reverse)
                marker.pushScale:SetMinMaxValues(0,cap)
                marker.pushScale:SetValue(amount)
                StylePushedMarker(view,marker,amount,lane,rc,ra,wc,wa,v2,trimTex,trimAmt)
                marker.pushGate:SetMinMaxValues(pushLo,pushThreshold)
                marker.pushGate:SetValue(hp)
                if trimTex and trimAmt and amount>trimAmt then
                    local trimPush=trimAmt+incomingReach
                    marker.pushNoOverlapGate:SetMinMaxValues(trimPush,trimPush+1)
                    marker.pushNoOverlapGate:SetValue(hp)
                else
                    marker.pushNoOverlapGate:SetMinMaxValues(0,1)
                    marker.pushNoOverlapGate:SetValue(1)
                end
                marker.pushLblLower:SetMinMaxValues(incomingReach,incomingReach+1)
                marker.pushLblLower:SetValue(hp)
                marker.pushLblUpper:SetMinMaxValues(pushLo,pushThreshold)
                marker.pushLblUpper:SetValue(hp)
                marker.pushWaitGate:SetValue(hp)
                marker.pushReadyGate:SetValue(hp)
                marker.pushScale:Show()
                marker.pushLabelWrap:Show()
            else
                marker.unpushGate:SetMinMaxValues(0,1)
                marker.unpushGate:SetValue(1)
                marker.unpushLblGate:SetMinMaxValues(0,1)
                marker.unpushLblGate:SetValue(1)
                if marker.pushScale then marker.pushScale:ClearAllPoints();marker.pushScale:Hide() end
                if marker.pushLabelWrap then marker.pushLabelWrap:Hide() end
            end
            if index>0 and (not Public(points) or marker.lower) then GateBlock(marker,index,points) end
            marker.scale:Show()
            marker.labelWrap:Show()
            shownAmount=amount
            if index==0 or (Public(points) and points==index) then
                shownTex=marker.scale:GetStatusBarTexture()
            end
        elseif marker then
            marker.spell=spell
            marker.scale:Hide()
            marker.labelWrap:Hide()
            if marker.pushScale then marker.pushScale:ClearAllPoints();marker.pushScale:Hide() end
            if marker.pushLabelWrap then marker.pushLabelWrap:Hide() end
        end
    end
    return shownAmount,shownTex
end

local function OnResize(overlay)
    local view=overlay.view
    if not view.anchor then return end
    if K.db and K.db.mode=="blocks" then
        if view.blockClip and view.blockClip:IsShown() then
            local incomingReach,lastIncomingTex=0,nil
            if K.db.v2 and K.db.v2.castPreview then
                local hp,cap=UnitHealth("target"),UnitHealthMax("target")
                if (not Public(hp) or (type(hp)=="number" and hp>0))
                    and (not Public(cap) or (type(cap)=="number" and cap>0)) then
                    local pLo,pHi,mLo,mHi,cLo,cHi=ActiveIncomingPreview()
                    incomingReach,lastIncomingTex=PaintCastPreview(view,hp,cap,pLo,pHi,mLo,mHi,cLo,cHi)
                end
            else
                HideCastPreview(view)
            end
            local w,h=BarGeometry(view)
            for _,pool in ipairs(view.blockMarkers or {}) do
                for _,marker in pairs(pool) do
                    if marker.amount and marker.scale:IsShown() then
                        local spell=marker.spell
                        local rc,ra,wc,wa=K.GetV2SpellStyle(spell)
                        StyleBlockMarker(view,marker,marker.amount,marker.lane,rc,ra,wc,wa,K.db.v2,marker.trimTex,marker.trimAmt)
                        if marker.pushScale and marker.pushScale:IsShown() then
                            if incomingReach>0 and lastIncomingTex then
                                AnchorCastBand(marker.pushScale,lastIncomingTex,false,w,h,view.vertical,view.reverse)
                                StylePushedMarker(view,marker,marker.amount,marker.lane,rc,ra,wc,wa,K.db.v2,marker.trimTex,marker.trimAmt)
                            else
                                marker.pushScale:ClearAllPoints()
                                marker.pushScale:Hide()
                                if marker.pushLabelWrap then marker.pushLabelWrap:Hide() end
                            end
                        end
                    end
                end
            end
        end
        return
    end
    for _,pool in ipairs(view.markers) do
        for _,marker in pairs(pool) do
            if marker.amount and marker.scale:IsShown() then
                StyleMarker(view,marker,marker.amount,marker.lane,marker.ready,marker.waiting,marker.cfg,marker.labelText,marker.coverLo,marker.coverHi,marker.swapCover)
            end
        end
    end
end

local thresholdCurves={}
local thresholdScale100

local function GetThresholdStepCurve(pct,below)
    local key=(below and "B:" or "A:")..tostring(pct)
    if thresholdCurves[key]~=nil then return thresholdCurves[key] or nil end
    if not (C_CurveUtil and type(C_CurveUtil.CreateCurve)=="function"
        and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step) then
        thresholdCurves[key]=false
        return nil
    end
    local ok,curve=pcall(C_CurveUtil.CreateCurve)
    if not ok or not curve or not Public(curve) then
        thresholdCurves[key]=false
        return nil
    end
    local frac=Clamp(pct/100,0.001,0.999)
    local okSet=pcall(curve.SetType,curve,Enum.LuaCurveType.Step)
    if okSet then
        if below then
            okSet=pcall(curve.AddPoint,curve,0,0)
                and pcall(curve.AddPoint,curve,math.min(1,frac+0.0005),1)
        else
            okSet=pcall(curve.AddPoint,curve,0,1)
                and pcall(curve.AddPoint,curve,math.max(0,frac-0.0005),0)
        end
    end
    thresholdCurves[key]=okSet and curve or false
    return thresholdCurves[key] or nil
end

local function GetScale100Curve()
    if CurveConstants and CurveConstants.ScaleTo100 then return CurveConstants.ScaleTo100 end
    if thresholdScale100~=nil then return thresholdScale100 or nil end
    if not (C_CurveUtil and type(C_CurveUtil.CreateCurve)=="function") then
        thresholdScale100=false
        return nil
    end
    local ok,curve=pcall(C_CurveUtil.CreateCurve)
    if not ok or not curve or not Public(curve) then
        thresholdScale100=false
        return nil
    end
    if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear then
        pcall(curve.SetType,curve,Enum.LuaCurveType.Linear)
    end
    local okPts=pcall(curve.AddPoint,curve,0,0) and pcall(curve.AddPoint,curve,1,100)
    thresholdScale100=okPts and curve or false
    return thresholdScale100 or nil
end

local function ThresholdCoverState(thresh,hp,cap)
    local pct=thresh.percent
    local below=thresh.below~=false
    if Public(hp) and Public(cap) and type(hp)=="number" and type(cap)=="number" and cap>0 then
        local hpPct=(hp/cap)*100
        local readyNow
        if below then readyNow=(hpPct<=pct) else readyNow=(hpPct>=pct) end
        return readyNow and 0 or 1,0,1,false
    end
    if type(UnitHealthPercent)=="function" then
        local stepCurve=GetThresholdStepCurve(pct,below)
        if stepCurve then
            local ok,val=pcall(UnitHealthPercent,"target",true,stepCurve)
            if ok and val~=nil then return val,0,1,false end
        end
        local scale100=GetScale100Curve()
        if scale100 then
            local ok,rawPct=pcall(UnitHealthPercent,"target",true,scale100)
            if ok and rawPct~=nil then
                if below then return rawPct,pct,pct+0.01,false
                else return rawPct,math.max(0,pct-0.01),pct,true end
            end
        end
    end
    return 1,0,1,false
end

local function PaintThresholdSlot(view,slot,thresh,lane,hp,cap,ready,waiting,v3)
    local pool=view.markers[slot]
    for index=1,5 do
        if pool[index] and pool[index].scale then pool[index].scale:Hide() end
    end
    local marker=pool[0]
    if thresh and thresh.percent then
        if not marker then marker=NewMarker(view.overlay);pool[0]=marker end
        marker.scale:SetMinMaxValues(0,100)
        marker.scale:SetValue(thresh.percent)
        local coverVal,cLo,cHi,swap=ThresholdCoverState(thresh,hp,cap)
        local pctLabel=K.FormatThresholdPercent and K.FormatThresholdPercent(thresh.percent) or (tostring(thresh.percent).."%")
        StyleMarker(view,marker,thresh.percent,lane,ready,waiting,v3,pctLabel,cLo,cHi,swap)
        marker.cover:SetValue(coverVal)
        marker.scale:Show()
    elseif marker then
        marker.scale:Hide()
    end
end

local function PaintSlot(view,slot,rows,lane,hp,cap,points,ready,waiting)
    local pool=view.markers[slot]
    for index=0,5 do
        local row=rows and rows[index]
        local amount=row and row[K.db.estimate]
        local marker=pool[index]
        if amount and (index==0 or not Public(points) or points==index) then
            if not marker then marker=NewMarker(view.overlay);pool[index]=marker end
            marker.scale:SetMinMaxValues(0,cap)
            marker.scale:SetValue(amount)
            StyleMarker(view,marker,amount,lane,ready,waiting)
            marker.cover:SetValue(hp)
            if index>0 and (not Public(points) or marker.lower) then Gate(marker,index,points) end
            marker.scale:Show()
        elseif marker then marker.scale:Hide() end
    end
end

local function UpdateBlocks(hp,cap)
    local v2=K.db.v2
    local pLo,pHi,mLo,mHi,cLo,cHi=ActiveIncomingPreview()
    local slotInfo={}
    for slot=1,2 do
        local spell=selected[slot]
        local rows=spell and K.GetDamageRows(spell)
        local points
        if rows and rows[1] and type(GetComboPoints)=="function" then points=GetComboPoints("player","target") end
        local lane=#selected==1 and "full" or (slot==1 and "first" or "second")
        local rc,ra,wc,wa
        if rows then rc,ra,wc,wa=K.GetV2SpellStyle(spell) end
        slotInfo[slot]={spell=spell,rows=rows,lane=lane,points=points,rc=rc,ra=ra,wc=wc,wa=wa}
    end
    -- Smaller damage threshold sits above the larger threshold so both overlapping blocks stay distinct.
    local function ActiveAmount(info)
        if not info.rows then return nil end
        local row=info.rows[0] or (Public(info.points) and info.points and info.points>0 and info.rows[info.points])
        return row and row[K.db.estimate]
    end
    local amt1,amt2=ActiveAmount(slotInfo[1]),ActiveAmount(slotInfo[2])
    local off1,off2=2,1
    local order={1,2}
    if amt1 and amt2 and amt2<amt1 then off1,off2=1,2;order={2,1} end
    local offsets={off1,off2}
    local clipOverlap=v2.noOverlap==true and amt1~=nil and amt2~=nil
    for _,view in ipairs(views) do
        if view.anchor then
            HideMarkers(view)
            EnsureBlockLayers(view)
            view.hpTrack:SetOrientation(view.vertical and "VERTICAL" or "HORIZONTAL")
            view.hpTrack:SetReverseFill(view.reverse)
            view.hpTrack:SetMinMaxValues(0,cap)
            view.hpTrack:SetValue(hp)
            local incomingReach,lastIncomingTex=PaintCastPreview(view,hp,cap,pLo,pHi,mLo,mHi,cLo,cHi)
            local s1,s2=order[1],order[2]
            local info1,info2=slotInfo[s1],slotInfo[s2]
            local firstAmt,firstTex=PaintBlockSlot(view,s1,info1.spell,info1.rows,info1.lane,hp,cap,info1.points,info1.rc,info1.ra,info1.wc,info1.wa,v2,offsets[s1],incomingReach,lastIncomingTex,nil,nil)
            local trimTex=(clipOverlap and firstAmt and firstTex) and firstTex or nil
            local trimAmt=trimTex and firstAmt or nil
            PaintBlockSlot(view,s2,info2.spell,info2.rows,info2.lane,hp,cap,info2.points,info2.rc,info2.ra,info2.wc,info2.wa,v2,offsets[s2],incomingReach,lastIncomingTex,trimTex,trimAmt)
            SyncTextMirror(view)
            view.overlay:Show()
        end
    end
end

UpdateMarkers=function()
    if not nameplateView.anchor and not targetView.anchor then return end
    local hp,cap=UnitHealth("target"),UnitHealthMax("target")
    if (Public(hp) and (type(hp)~="number" or hp<=0)) or (Public(cap) and (type(cap)~="number" or cap<=0)) then
        ClearInFlight()
        for _,view in ipairs(views) do
            HideCastPreview(view)
            ClearPushedAnchors(view)
            ClearTextMirror(view)
            if view.overlay then view.overlay:Hide() end
        end
        return
    end
    if K.db and K.db.mode=="blocks" then
        UpdateBlocks(hp,cap)
        return
    end
    if K.db and K.db.mode=="thresholds" then
        for _,view in ipairs(views) do
            if view.anchor then HideBlockLayers(view) end
        end
        local v3=K.db.v3
        for slot=1,2 do
            local spell=selected[slot]
            local thresh=spell and K.GetThreshold and K.GetThreshold(spell)
            local lane=#selected==1 and "full" or (slot==1 and "first" or "second")
            local ready,waiting
            if thresh then ready,waiting=K.GetV3SpellColors(spell) end
            for _,view in ipairs(views) do
                if view.anchor then PaintThresholdSlot(view,slot,thresh,lane,hp,cap,ready,waiting,v3) end
            end
        end
        for _,view in ipairs(views) do if view.anchor then view.overlay:Show() end end
        return
    end
    for _,view in ipairs(views) do
        if view.anchor then HideBlockLayers(view) end
    end
    for slot=1,2 do
        local spell=selected[slot]
        local rows=spell and K.GetDamageRows(spell)
        local points
        if rows and rows[1] and type(GetComboPoints)=="function" then points=GetComboPoints("player","target") end
        local lane=#selected==1 and "full" or (slot==1 and "first" or "second")
        local ready,waiting
        if rows then ready,waiting=K.GetSpellColors(spell) end
        for _,view in ipairs(views) do
            if view.anchor then PaintSlot(view,slot,rows,lane,hp,cap,points,ready,waiting) end
        end
    end
    for _,view in ipairs(views) do if view.anchor then view.overlay:Show() end end
end

local function Bind(view,target,bar)
    local v=bar~=nil and Read(bar.GetOrientation,bar)=="VERTICAL"
    local r=bar~=nil and Read(bar.GetReverseFill,bar)==true
    if view.anchor==target and view.bar==bar and view.vertical==v and view.reverse==r then return false end
    view.anchor,view.bar,view.vertical,view.reverse=target,bar,v,r
    view.mirrorSources,view.mirrorScanAt=nil,nil
    HideCastPreview(view)
    ClearPushedAnchors(view)
    ClearTextMirror(view)
    view.blockBaseLevel,view.castPreviewLevel=nil,nil
    local overlay=view.overlay
    if overlay then overlay:ClearAllPoints() end
    if not target then
        if overlay then
            if UIParent and overlay:GetParent()~=UIParent then overlay:SetParent(UIParent) end
            overlay:Hide()
        end
    else
        if not overlay then
            overlay=CreateFrame("Frame",nil,target)
            view.overlay=overlay
            overlay.view=view
            overlay:EnableMouse(false)
            overlay:SetScript("OnSizeChanged",OnResize)
        end
        if overlay:GetParent()~=target then overlay:SetParent(target) end
        overlay:SetAllPoints(target)
    end
    return true
end

local function StopWatchingPlate()
    plate=nil
    if ticker then ticker:Cancel();ticker=nil end
    Bind(nameplateView,nil,nil)
end

function K.RefreshPlates()
    if K.db and K.db.enabled then selected=K.GetSelectedSpells() end
    local wantCast=K.db and K.db.enabled and K.db.mode=="blocks" and K.db.v2 and K.db.v2.castPreview==true
    if not K.db or not K.db.enabled or (#selected==0 and not wantCast) or not Read(UnitCanAttack,"player","target") then
        ClearInFlight()
        StopWatchingPlate()
        Bind(targetView,nil,nil)
        return
    end
    local stock=K.db.targetFrame==true and TargetHealthBar() or nil
    Bind(targetView,stock,stock)
    plate=Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit,"target")
    Bind(nameplateView,HealthBarForPlate(plate))
    UpdateMarkers()
    if Accessible(plate) and (Plater or Accessible(plate.PlaterAnchorFrame)) then
        if not ticker and C_Timer and C_Timer.NewTicker then
            ticker=C_Timer.NewTicker(.25,function()
                if Bind(nameplateView,HealthBarForPlate(plate)) then UpdateMarkers() end
            end)
        end
    elseif ticker then ticker:Cancel();ticker=nil end
end

local castStarts={UNIT_SPELLCAST_START=true,UNIT_SPELLCAST_CHANNEL_START=true,UNIT_SPELLCAST_DELAYED=true,UNIT_SPELLCAST_CHANNEL_UPDATE=true}
local castEnds={UNIT_SPELLCAST_STOP=true,UNIT_SPELLCAST_FAILED=true,UNIT_SPELLCAST_INTERRUPTED=true,UNIT_SPELLCAST_CHANNEL_STOP=true}

local events=CreateFrame("Frame")
for _,name in ipairs({"PLAYER_TARGET_CHANGED","PLAYER_ENTERING_WORLD","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_ENABLED","PLAYER_ENTER_COMBAT","PLAYER_LEAVE_COMBAT","PLAYER_DEAD"}) do events:RegisterEvent(name) end
for _,name in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FACTION","UNIT_COMBAT"}) do events:RegisterUnitEvent(name,"target") end
events:RegisterUnitEvent("UNIT_POWER_UPDATE","player")
events:RegisterUnitEvent("UNIT_POWER_FREQUENT","player")
for name in pairs(castStarts) do pcall(events.RegisterUnitEvent,events,name,"player") end
for name in pairs(castEnds) do pcall(events.RegisterUnitEvent,events,name,"player") end
pcall(events.RegisterUnitEvent,events,"UNIT_SPELLCAST_SENT","player")
pcall(events.RegisterUnitEvent,events,"UNIT_SPELLCAST_SUCCEEDED","player")
events:SetScript("OnEvent",function(_,event,unit,arg2,arg3,arg4,arg5)
    if event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" then UpdateMarkers()
    elseif event=="UNIT_COMBAT" then
        if ConsumeProjectileImpact(arg2,arg5) and K.db and K.db.mode=="blocks" then UpdateMarkers() end
    elseif event=="UNIT_POWER_UPDATE" or event=="UNIT_POWER_FREQUENT" then
        if not Public(arg2) or not arg2 or arg2=="COMBO_POINTS" then UpdateMarkers() end
    elseif event=="UNIT_SPELLCAST_SENT" then
        local castGUID=Public(arg3) and type(arg3)=="string" and arg3~="" and arg3 or nil
        if castGUID then
            local now=Now()
            for id,entry in pairs(sentCasts) do
                if now>0 and now-entry.at>30 then sentCasts[id]=nil end
            end
            sentCasts[castGUID]={
                targetName=Public(arg2) and type(arg2)=="string" and arg2 or nil,
                spellID=Public(arg4) and type(arg4)=="number" and arg4 or nil,
                at=now,
            }
        end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        completedCastID=Public(arg2) and type(arg2)=="string" and arg2 or nil
        castingSpellID=nil
        TrackProjectileLaunch(arg2,arg3)
        if K.db and K.db.mode=="blocks" then UpdateMarkers() end
    elseif castStarts[event] then
        completedCastID=nil
        castingSpellID=Public(arg3) and arg3 or nil
        if K.db and K.db.mode=="blocks" then UpdateMarkers() end
    elseif castEnds[event] then
        if (event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and Public(arg2) then
            sentCasts[arg2]=nil
        end
        completedCastID=nil
        castingSpellID=nil
        if K.db and K.db.mode=="blocks" then UpdateMarkers() end
    elseif event=="NAME_PLATE_UNIT_ADDED" then
        if not Public(unit) then return end
        local added=Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit)
        platesByUnit[unit]=added
        if added and (added==plate or Read(UnitIsUnit,unit,"target")) then K.RefreshPlates() end
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        if not Public(unit) then return end
        if plate and platesByUnit[unit]==plate then StopWatchingPlate() end
        platesByUnit[unit]=nil
    elseif event=="PLAYER_ENTER_COMBAT" then
        autoAttacking=true
        if K.db and K.db.mode=="blocks" then UpdateMarkers() end
    elseif event=="PLAYER_LEAVE_COMBAT" or event=="PLAYER_DEAD" then
        autoAttacking=false
        if K.db and K.db.mode=="blocks" then UpdateMarkers() end
    elseif event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_ENTERING_WORLD" then
        ClearInFlight();sentCasts={};SyncAutoAttack();K.RefreshPlates()
    elseif event=="PLAYER_REGEN_ENABLED" then
        SyncAutoAttack();K.RefreshPlates()
    else K.RefreshPlates() end
end)
