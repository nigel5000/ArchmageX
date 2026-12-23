local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local state={}
local samplePeriod,maxSamples,maxReports,maxReportSize=0.1,302,8,131072
local unitFlags={fall="IsFalling",swim="IsSwimming",sub="IsSubmerged",fly="IsFlying",mount="IsMounted",taxi="UnitOnTaxi",vehicle="UnitInVehicle",dead="UnitIsDeadOrGhost"}
local optionalNames={"GetUnitPitch","GetPlayerPitch","GetCameraPitch","IsAscending","IsDescending","GetTimeFalling"}
PCS.altitudeProbe=state

local function Num(value,low,high)
    return PCS.Number(value) and value>=low and value<=high and value or nil
end
local function Number(value) return PCS.Number(value) and string.format("%.4f",value) or "?" end
local function Bool(value)
    if not PCS.Public(value) then return end
    if value==true or value==1 then return true end
    if value==false or value==0 then return false end
end
local function Flag(value) return value==true and "1" or value==false and "0" or "?" end
local function Map(value) return Num(value,0,1000000) and value==math.floor(value) and value or nil end
local function ReadNumber(fn,low,high,...)
    return Num(PCS.Read(fn,...),low,high)
end
local function Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Personal Combat Stats: "..text) end
end
local function Saved()
    if not state.saved then
        local saved=PCS.db.altitudeProbe
        local clean={version=1,reports={}}
        if PCS.CatalogPublicTable(saved) and PCS.Public(saved.version) and saved.version==1 and PCS.CatalogPublicTable(saved.reports) then
            for i=math.max(1,#saved.reports-maxReports+1),#saved.reports do
                local text=saved.reports[i]
                if PCS.Public(text) and type(text)=="string" and #text<=maxReportSize then clean.reports[#clean.reports+1]=text end
            end
        end
        PCS.db.altitudeProbe=clean;state.saved=clean
    end
    return state.saved
end
local function GlideAPI()
    return PCS.CatalogPublicTable(C_PlayerInfo) and C_PlayerInfo.GetGlidingInfo or nil
end
local function Capture(at)
    local row={at=at}
    for key,name in pairs(unitFlags) do
        if key=="mount" then row[key]=Bool(PCS.Read(_G[name]))
        else row[key]=Bool(PCS.Read(_G[name],"player")) end
    end
    row.move=Bool(PCS.Read(IsPlayerMoving));row.online=Bool(PCS.Read(IsLoggedIn))
    local instance=PCS.CatalogCall(IsInInstance)
    row.instance=instance and Bool(instance[1])
    local pvpAPI=PCS.CatalogPublicTable(C_PvP) and C_PvP.GetZonePVPInfo or GetZonePVPInfo
    local pvp=PCS.CatalogCall(pvpAPI)
    if pvp and PCS.Public(pvp[1]) and (pvp[1]==nil or type(pvp[1])=="string") then row.pvp=pvp[1] or "none" end
    if state.loading or state.away then row.excluded="loading"
    elseif row.online~=true then row.excluded="player unavailable"
    elseif row.instance~=false then row.excluded="instance or unreadable instance state"
    elseif instance and (not PCS.Public(instance[2]) or instance[2]~=nil and instance[2]~="none") then row.excluded="instance type excluded"
    elseif not row.pvp then row.excluded="PvP state unavailable"
    elseif row.pvp=="arena" or row.pvp=="combat" then row.excluded="PvP combat area"
    elseif row.taxi~=false or row.vehicle~=false or row.dead~=false then row.excluded="taxi, vehicle, death or unreadable travel state" end
    if not row.excluded then
        local pos=PCS.CatalogCall(UnitPosition,"player")
        if pos then
            row.x=Num(pos[1],-1e7,1e7);row.y=Num(pos[2],-1e7,1e7)
            row.z=Num(pos[3],-1e7,1e7);row.map=Map(pos[4])
        end
        local speeds=PCS.CatalogCall(GetUnitSpeed,"player")
        if speeds then
            row.speed=Num(speeds[1],0,1000);row.runMax=Num(speeds[2],0,1000)
            row.flyMax=Num(speeds[3],0,1000);row.swimMax=Num(speeds[4],0,1000)
        end
        row.unitPitch=ReadNumber(GetUnitPitch,-360,360,"player")
        row.playerPitch=ReadNumber(GetPlayerPitch,-360,360)
        row.cameraPitch=ReadNumber(GetCameraPitch,-360,360)
        row.up=Bool(PCS.Read(IsAscending));row.down=Bool(PCS.Read(IsDescending))
        row.fallTime=ReadNumber(GetTimeFalling,0,1000000)
        local glide=PCS.CatalogCall(GlideAPI())
        if glide then row.glide=Bool(glide[1]);row.glideSpeed=Num(glide[3],0,1000) end
    end
    row.mode=row.swim and "swim" or row.fly and "flight" or row.fall and "jump/fall" or
        row.swim==false and row.fly==false and row.fall==false and "ground" or "unknown"
    return row
end

-- Residuals are hypotheses. No direction or altitude is inferred here.
function PCS.AnalyzeAltitudeProbeInterval(previous,current)
    local out={note=current.excluded or "baseline",comparable=false}
    if not previous then return out end
    local dt=current.at-previous.at;out.dt=dt
    if current.excluded or previous.excluded then out.note=current.excluded or "after excluded interval";return out end
    if dt<=0 or dt>0.5 then out.note="sampling gap";return out end
    if not current.map or current.map~=previous.map then out.note="map change or unavailable map";return out end
    if not current.x or not current.y or not previous.x or not previous.y then out.note="X/Y unavailable";return out end
    out.dx=current.x-previous.x;out.dy=current.y-previous.y
    local horizontal=math.sqrt(out.dx*out.dx+out.dy*out.dy);out.xy=horizontal/dt
    if current.z and previous.z then out.zRate=(current.z-previous.z)/dt end
    if not current.speed or not previous.speed then out.note="API speed unavailable";return out end
    out.api=(current.speed+previous.speed)*0.5
    local limit=math.max(7,current.speed,previous.speed)
    if horizontal>limit*dt*3+5 then out.note="abrupt position jump";return out end
    local square=out.api*out.api-out.xy*out.xy
    if square < -math.max(1,out.api*out.api)*1e-8 then out.note="X/Y exceeds API speed";return out end
    out.residual=math.sqrt(math.max(0,square))
    if current.fall==nil or current.swim==nil or current.fly==nil then out.note="movement state unavailable";return out end
    if math.abs(current.speed-previous.speed)>math.max(0.5,limit*0.05) then out.note="speed transition";return out end
    if current.mode~=previous.mode then out.note="movement-state transition";return out end
    if previous.dx and previous.dy and horizontal>0.01 then
        local prior=math.sqrt(previous.dx*previous.dx+previous.dy*previous.dy)
        if prior>0.01 and (out.dx*previous.dx+out.dy*previous.dy)/(horizontal*prior)<0.965925826 then
            out.note="turn greater than 15 degrees";return out
        end
    end
    out.comparable=true
    out.note=out.xy<0.1 and out.api>0.1 and "zero X/Y: vertical motion OR blocked/reported movement" or
        out.residual<math.max(0.1,out.api*0.02) and "near noise floor" or "candidate only: direction unknown"
    return out
end

local function Inventory()
    local list={}
    for _,name in ipairs({"UnitPosition","GetUnitSpeed","IsFalling","IsSwimming","IsSubmerged","IsFlying"}) do list[#list+1]=name.."="..(type(_G[name])=="function" and "present" or "missing") end
    for _,name in ipairs(optionalNames) do list[#list+1]=name.."="..(type(_G[name])=="function" and "present" or "missing") end
    list[#list+1]="C_PlayerInfo.GetGlidingInfo="..(type(GlideAPI())=="function" and "present" or "missing")
    return table.concat(list,"; ")
end
local function BuildInfo()
    local info=PCS.CatalogCall(GetBuildInfo);local values={}
    for _,i in ipairs({1,2,4}) do
        local value=info and info[i]
        if PCS.Number(value) then values[#values+1]=Number(value)
        elseif PCS.CatalogText(value) then values[#values+1]=value:gsub("[%c|]","_"):sub(1,40)
        else values[#values+1]="?" end
    end
    return table.concat(values," / ")
end
local columns={"t","dt","speed","api","xy","residual","z","zRate","unitPitch","playerPitch","cameraPitch","glideSpeed","fallTime","map","dx","dy","runMax","flyMax","swimMax"}
local flags={"fall","swim","sub","fly","move","mount","glide","up","down"}
local function Report(run,finish)
    local comparable,zeroXYAir,zeroXYAirSpeed,positive=0,0,0,0
    local maxResidual,zMin,zMax,sMin,sMax=0
    local modes={}
    for _,row in ipairs(run.samples) do
        if row.z then zMin=math.min(zMin or row.z,row.z);zMax=math.max(zMax or row.z,row.z) end
        if row.speed then sMin=math.min(sMin or row.speed,row.speed);sMax=math.max(sMax or row.speed,row.speed) end
        if row.comparable then
            comparable=comparable+1;maxResidual=math.max(maxResidual,row.residual or 0)
            if (row.residual or 0)>0.1 then positive=positive+1 end
            if row.fall and row.xy<0.1 then zeroXYAir=zeroXYAir+1;if row.speed and row.speed>0.1 then zeroXYAirSpeed=zeroXYAirSpeed+1 end end
            local mode=modes[row.mode] or {n=0,xy=0,api=0,residual=0};modes[row.mode]=mode
            mode.n=mode.n+1;mode.xy=mode.xy+row.xy;mode.api=mode.api+row.api;mode.residual=mode.residual+row.residual
        end
    end
    local lines={"PERSONAL COMBAT STATS v"..PCS.version.." - VERTICAL MOTION PROBE (schema 1)",
        "EXPERIMENTAL: residual is not validated vertical velocity. No altitude, distance or saved stat is updated by this probe.",
        "Run: "..run.label.." | Started: "..run.stamp.." | Requested: "..Number(run.duration).."s | End: "..(finish or "active snapshot"),
        "Client version / build / interface: "..run.build,"Sources: "..run.inventory,
        "Samples: "..#run.samples.." | Comparable intervals: "..comparable.." | Residual >0.1: "..positive,
        "API current speed range: "..Number(sMin).." .. "..Number(sMax).." yd/s | Max comparable residual: "..Number(maxResidual).." yd/s",
        "Raw Z range: "..Number(zMin).." .. "..Number(zMax).." | Constant Z, especially zero, is not a measured altitude.",
        "Airborne + X/Y <0.1: "..zeroXYAir.." comparable intervals; API speed >0.1 in "..zeroXYAirSpeed.." of them.",
        "api=(previous+current speed)/2; xy=horizontal displacement/dt; residual=sqrt(api^2-xy^2), only when nonnegative.",
        "Comparable excludes loading/instances/PvP/taxi/vehicle/death, hidden inputs, gaps, map changes, large jumps, speed/state transitions and sharp turns.",
        "Even comparable residual can reflect blocked movement, sampling, curved paths or speed semantics. Up/down and pitch units/sign are NOT assumed.",
        "Pitch and gliding columns are raw optional API observations. ? means missing, hidden or invalid, never zero."}
    for _,name in ipairs({"ground","jump/fall","swim","flight"}) do
        local mode=modes[name]
        if mode then lines[#lines+1]="Mode "..name..": n="..mode.n.." mean API="..Number(mode.api/mode.n).." XY="..Number(mode.xy/mode.n).." residual="..Number(mode.residual/mode.n).." yd/s" end
    end
    lines[#lines+1]="RAW CSV (speed units: yards/sec; raw Z/pitch/glide units require validation):"
    lines[#lines+1]=table.concat(columns,",")..","..table.concat(flags,",")..",comparable,mode,note"
    for _,row in ipairs(run.samples) do
        local values={}
        for _,key in ipairs(columns) do values[#values+1]=Number(row[key]) end
        for _,key in ipairs(flags) do values[#values+1]=Flag(row[key]) end
        values[#values+1]=Flag(row.comparable);values[#values+1]=row.mode;values[#values+1]=row.note
        for i,value in ipairs(values) do if value:find('[,"\r\n]') then values[i]='"'..value:gsub('"','""')..'"' end end
        lines[#lines+1]=table.concat(values,",")
    end
    return table.concat(lines,"\n")
end

local function Monitor()
    if not state.window then
        local frame=CreateFrame("Frame","PersonalCombatStatsAltitudeProbe",UIParent);state.window=frame
        frame:SetSize(386,188);frame:SetPoint("CENTER",UIParent,"CENTER",290,-180)
        frame:SetFrameStrata("DIALOG");frame:SetClampedToScreen(true);frame:SetMovable(true);frame:EnableMouse(true)
    if ArchmageX and ArchmageX.MakeToplevel then ArchmageX.MakeToplevel(frame) elseif frame.SetToplevel then frame:SetToplevel(true) end
        frame:RegisterForDrag("LeftButton");frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        PCS.UIPanel(frame,0.96,{crown=true,corners=true,headerH=28})
        local C=PCS.UI.C
        local function Text(text,size,y,x,col)
            x=x or 14
            local fs=PCS.UIFont(frame,text,size);fs:SetPoint("TOPLEFT",frame,"TOPLEFT",x,y);fs:SetWidth(372-x);fs:SetHeight(16);fs:SetJustifyH("LEFT");fs:SetWordWrap(false)
            if col then fs:SetTextColor(unpack(col)) end
            return fs
        end
        Text("VERTICAL MOTION PROBE",11.5,-11,22)
        frame.time=Text("",11,-38);frame.speed=Text("",11,-56);frame.residual=Text("",11,-74)
        frame.flags=Text("",10,-94,14,C.muted);frame.note=Text("",9,-112,14,C.muted)
        local warning=Text("Hypothesis only; up/down and altitude unverified",9,-130);warning:SetTextColor(1,0.8,0.35)
        PCS.UIButton(frame,"Copy Reports",108,function() PCS.ShowAltitudeProbeReport() end):SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",14,12)
        Text("/pcs altitude stop",10,-154,132,C.muted)
        PCS.UIButton(frame,"X",22,function() frame:Hide() end,"close"):SetPoint("TOPRIGHT",frame,"TOPRIGHT",-8,-7)
    end
    local frame=state.window;local run=state.run;local row=state.latest or {}
    PCS.PutUI(frame.time,run and run.label.."  "..Number(row.t or 0).." / "..run.duration.." sec" or "Saved. Use Copy Reports, or close this window.")
    PCS.PutUI(frame.speed,"API "..Number(row.speed).." / X/Y "..Number(row.xy).." yd/s")
    PCS.PutUI(frame.residual,"Unsigned residual "..Number(row.residual).." yd/s")
    PCS.PutUI(frame.flags,"Jump/fall "..Flag(row.fall).."; Swim "..Flag(row.swim).."; Pitch "..Number(row.unitPitch or row.playerPitch))
    PCS.PutUI(frame.note,(row.note or "Waiting for samples"):sub(1,68))
    return frame
end

function PCS.AltitudeProbeStatus()
    local run=state.run
    return run and "Probe "..run.label.." recording; "..#run.samples.." samples. /pcs altitude stop saves early." or
        #Saved().reports.." saved probe reports. /pcs altitude probe jump 15 starts; /pcs altitude report copies results."
end
function PCS.StartAltitudeProbe(label,duration)
    label=PCS.CatalogText(label) and label:lower() or "test"
    if #label>24 or not label:match("^[%w_%-]+$") then return nil,"Probe label: 1-24 letters, numbers, underscores or hyphens." end
    duration=duration or 15
    if not Num(duration,5,30) then return nil,"Probe duration must be 5-30 seconds." end
    local at=PCS.Read(GetTime);if not PCS.Number(at) then return nil,"Probe cannot start: clock unavailable." end
    if state.run then PCS.StopAltitudeProbe("replaced by next probe") end
    Saved();state.run={label=label,duration=duration,started=at,stamp=PCS.FormatTimestamp(PCS.CurrentTimestamp()),build=BuildInfo(),inventory=Inventory(),samples={}}
    state.latest=nil;PCS.PollAltitudeProbe(true);Monitor():Show()
    return true,"Vertical probe '"..label.."' recording for "..duration.." seconds. Move now; /pcs altitude report copies the results."
end
function PCS.PollAltitudeProbe(force)
    local run=state.run;if not run then return end
    local at=PCS.Read(GetTime)
    if not PCS.Number(at) then PCS.StopAltitudeProbe("clock unavailable");return end
    if at<run.started or run.last and at<run.last.at then PCS.StopAltitudeProbe("clock moved backwards");return end
    if not force and run.last and at-run.last.at<samplePeriod-0.00001 then return end
    local row=Capture(at);row.t=at-run.started
    local analyzed=PCS.AnalyzeAltitudeProbeInterval(run.last,row)
    for key,value in pairs(analyzed) do row[key]=value end
    run.samples[#run.samples+1]=row;run.last=row;state.latest=row
    if #run.samples>=maxSamples or row.t>=run.duration-0.00001 then PCS.StopAltitudeProbe("completed")
    elseif state.window then Monitor() end
end
function PCS.StopAltitudeProbe(why)
    local run=state.run;if not run then return nil end
    state.run=nil
    local text=Report(run,why or "stopped")
    if #text<=maxReportSize then
        local reports=Saved().reports;reports[#reports+1]=text
        while #reports>maxReports do table.remove(reports,1) end
        state.lastReport=text
        Say("Vertical probe '"..run.label.."' saved ("..#run.samples.." samples). /pcs altitude report to copy.")
    else Say("Probe report exceeded its size bound and was not saved.") end
    if state.window then Monitor() end
    return text
end
function PCS.ShowAltitudeProbeReport()
    local lines={"VERTICAL MOTION EXPERIMENT - last "..maxReports.." completed runs are retained across reloads.",
        "No result in this report has been added to altitude, distance or combat totals. A movement label is your test description, not a verified direction."}
    if state.run then lines[#lines+1]=Report(state.run,"active snapshot; still recording") end
    local reports=Saved().reports
    if #reports==0 and not state.run then lines[#lines+1]="No probe yet. Example: /pcs altitude probe jump 15. Then jump in place outdoors; /pcs altitude report when it finishes." end
    for i=#reports,1,-1 do lines[#lines+1]=reports[i] end
    PCS.ShowReport(table.concat(lines,"\n\n"),"Experimental Vertical Motion Report")
end
function PCS.AltitudeProbeCommand(argument)
    local action,rest=(argument or ""):match("^%s*(%S*)%s*(.-)%s*$");action=action:lower()
    if action=="probe" then
        local label,duration=rest:match("^(%S+)%s*(.-)$")
        if not label then label,duration="test","" end
        if duration~="" and not tonumber(duration) then Say("Probe duration must be 5-30 seconds.");return true end
        local _,message=PCS.StartAltitudeProbe(label,duration=="" and 15 or tonumber(duration))
        Say(message);return true
    elseif action=="stop" then if not PCS.StopAltitudeProbe("manual stop") then Say("No vertical probe is recording.") end;return true
    elseif action=="report" then PCS.ShowAltitudeProbeReport();return true end
end
function PCS.InitializeAltitudeProbe()
    Saved()
    local frame=CreateFrame("Frame");state.events=frame
    frame:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_LOGOUT" then PCS.StopAltitudeProbe("logout")
        elseif event=="PLAYER_LEAVING_WORLD" then state.away=true
        elseif event=="PLAYER_ENTERING_WORLD" then state.away=false
        elseif event=="LOADING_SCREEN_ENABLED" then state.loading=true
        elseif event=="LOADING_SCREEN_DISABLED" then state.loading=false end
        if state.run then state.run.last=nil end
    end)
    for _,event in ipairs({"PLAYER_LOGOUT","PLAYER_LEAVING_WORLD","PLAYER_ENTERING_WORLD","LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED"}) do pcall(frame.RegisterEvent,frame,event) end
end
