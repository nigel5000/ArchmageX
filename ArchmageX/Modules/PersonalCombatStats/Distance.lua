local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local previous, loading
local sampleA, sampleB, useSampleA = {}, {}, true

function PCS.FormatDistance(yards,full)
    local function Small(value)
        return PCS.FormatNumber(value,PCS.db.distanceDecimals and (full and 2 or 1) or 0)
    end
    if PCS.db.distanceUnits=="metric" then
        local meters=yards*0.9144
        if not full and not PCS.db.expandedDistance then return Small(meters).." M" end
        return Small(meters).." M / "..PCS.FormatNumber(meters/1000,full and 3 or 2).." KM"
    end
    local feet=yards*3
    if not full and not PCS.db.expandedDistance then return Small(feet).." Ft" end
    return Small(feet).." Ft / "..PCS.FormatNumber(feet/5280,full and 3 or 2).." Mi"
end

function PCS.SetDistanceUnits(units)
    if units~="imperial" and units~="metric" then return end
    PCS.db.distanceUnits=units;PCS.RefreshUI()
end

local function Status(reason)
    if PCS.distanceStatus ~= reason then
        PCS.distanceStatus = reason
        PCS.Trace("DISTANCE_STATE",reason)
    end
end

local function ClearContinuity()
    if PCS.CatalogEach then PCS.CatalogEach(function(data) data.snap.dropDistance=0;data.snap.priorSpeed=nil end) end
end

function PCS.RebaseDistance(reason)
    previous = nil
    ClearContinuity()
    Status(reason or "Starting a new position sample")
end

function PCS.DistanceDetail(scope)
    local owner=scope or PCS.db
    local text="Recorded distance: "..PCS.FormatDistance(owner.totals.distance,true)..(scope and "." or " since Reset.")
    local estimated=owner.catalog and owner.catalog.v.estimatedDistance
    if PCS.Number(estimated) and estimated>0 then
        text=text.." Includes "..PCS.FormatDistance(estimated,true).." estimated from current movement speed where coordinates were unavailable. Vertical travel is not measured in those samples."
    end
    if not scope then text=text.." "..(PCS.distanceStatus or "Starting").."." end
    return text
end

function PCS.PollDistance()
    if loading then PCS.RebaseDistance("Loading screen"); return end
    local taxi = PCS.Read(UnitOnTaxi,"player")
    if taxi ~= false then
        if taxi~=true and previous and previous.moving then PCS.MarkRowGap("distance","Taxi state was unavailable during movement.") end
        PCS.RebaseDistance(taxi == true and "Flight path excluded" or "Taxi state unavailable")
        return
    end
    local vehicle = PCS.Read(UnitInVehicle,"player")
    if vehicle ~= false then
        if vehicle~=true and previous and previous.moving then PCS.MarkRowGap("distance","Vehicle state was unavailable during movement.") end
        PCS.RebaseDistance(vehicle == true and "Vehicle excluded" or "Vehicle state unavailable")
        return
    end
    local speed = PCS.Read(GetUnitSpeed,"player")
    if not PCS.Number(speed) or speed < 0 or speed > 1000 then speed = nil end
    local moving, falling = PCS.Read(IsPlayerMoving), PCS.Read(IsFalling)
    local ok, x, y, z, map
    if type(UnitPosition) == "function" then ok, x, y, z, map = pcall(UnitPosition,"player") end
    local positioned=ok and PCS.Number(x) and PCS.Number(y) and PCS.Number(z) and PCS.Number(map) and
        math.abs(x)<=10000000 and math.abs(y)<=10000000 and math.abs(z)<=10000000 and
        map>=0 and map==math.floor(map)
    if not positioned and not speed then
        if previous and previous.moving or moving==true or falling==true then
            PCS.MarkRowGap("distance","Position and current movement speed were unavailable during movement.")
        end
        PCS.RebaseDistance("Position and current movement speed unavailable here")
        return
    end
    if type(moving)~="boolean" and type(falling)~="boolean" and not speed then
        if previous and previous.moving then PCS.MarkRowGap("distance","Movement state became unavailable.") end
        PCS.RebaseDistance("Movement state unavailable")
        return
    end
    -- Current speed is a permitted estimate when world positions are hidden
    -- (for example inside instances). Never use the maximum run-speed return
    -- or invent a vertical displacement from speed/falling state.
    local current = useSampleA and sampleA or sampleB
    useSampleA = not useSampleA
    current.kind = positioned and "position" or "speed"
    current.at = GetTime()
    current.speed = speed or 0
    current.moving = moving==true or falling==true or speed~=nil and speed>0
    if positioned then current.x,current.y,current.z,current.map=x,y,z,map
    else current.x,current.y,current.z,current.map=nil,nil,nil,nil end
    local last = previous
    previous = current
    if not last or last.kind~=current.kind then
        ClearContinuity()
        Status(positioned and "Position baseline established" or "Movement-speed estimate baseline established; vertical coordinates unavailable")
        return
    end
    local elapsed = current.at-last.at
    if last.map~=current.map or elapsed<=0 or elapsed>1 then
        if last.map==current.map and elapsed>1 and (last.moving or current.moving) then PCS.MarkRowGap("distance","A movement sampling interval was missed.") end
        ClearContinuity()
        Status("Map change or sample gap excluded")
        return
    end
    if not current.moving and not last.moving then
        Status(positioned and "Stationary" or "Stationary; movement-speed estimate available, vertical coordinates unavailable")
        return
    end
    local distance,dz
    if positioned then
        local dx,dy=x-last.x,y-last.y
        dz=z-last.z
        local horizontal = math.sqrt(dx*dx+dy*dy)
        local observedSpeed = math.max(7,last.speed,current.speed)
        -- Permit normal acceleration and vertical falling, but reject abrupt
        -- displacement. Never bridge a taxi, unreadable or loading interval.
        if horizontal > observedSpeed*elapsed*1.5+1 or math.abs(dz) > math.max(80,observedSpeed*1.5)*elapsed+1 then
            ClearContinuity()
            Status("Abrupt position jump excluded")
            return
        end
        distance=math.sqrt(dx*dx+dy*dy+dz*dz)
    else
        -- Average the two public current-speed samples, including start/stop
        -- transitions. Only adjacent accepted samples may contribute.
        distance=(last.speed+current.speed)*0.5*elapsed
    end
    local total = PCS.db.totals.distance+distance
    if PCS.Number(total) then
        PCS.db.totals.distance=total;PCS.HistoryTotal("distance",distance)
        if PCS.CatalogMovement then PCS.CatalogMovement(distance,dz,elapsed,last,current) end
    end
    Status(positioned and "Tracking 3D movement" or "Estimating distance from current movement speed; vertical coordinates unavailable")
end

function PCS.DistanceEvent(event,unit)
    if event=="PLAYER_LEAVING_WORLD" or event=="LOADING_SCREEN_ENABLED" then
        loading=true; PCS.RebaseDistance("Loading screen")
    elseif event=="PLAYER_ENTERING_WORLD" or event=="LOADING_SCREEN_DISABLED" then
        loading=false; PCS.RebaseDistance("World position changed")
    elseif event=="PLAYER_CONTROL_LOST" or event=="PLAYER_CONTROL_GAINED" or
        event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
        PCS.RebaseDistance("Movement transition")
    elseif (event=="UNIT_ENTERED_VEHICLE" or event=="UNIT_EXITED_VEHICLE") and PCS.Public(unit) and unit=="player" then
        PCS.RebaseDistance("Vehicle transition")
    end
end

function PCS.InitializeDistance()
    local frame = CreateFrame("Frame")
    PCS.distanceFrame = frame
    frame:SetScript("OnEvent",function(_,event,unit) PCS.DistanceEvent(event,unit) end)
    for _, event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","LOADING_SCREEN_ENABLED","LOADING_SCREEN_DISABLED",
        "PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST"}) do
        pcall(frame.RegisterEvent,frame,event)
    end
    for _, event in ipairs({"UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE"}) do
        pcall(frame.RegisterUnitEvent,frame,event,"player")
    end
    PCS.PollDistance()
end
