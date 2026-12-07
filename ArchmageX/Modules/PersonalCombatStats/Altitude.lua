local _, _AMX = ...; local PCS = _AMX and _AMX.Module and _AMX.Module("PersonalCombatStats") or _AMX
local reason="Altitude unavailable: no supported real-height source has been verified for this client. UnitPosition has a Z slot, but it normally returns a placeholder zero. Calibration cannot recover a missing height."
local limit=10000000
local function Height(value) return PCS.Number(value) and math.abs(value)<=limit end
local function MapKey(value)
    if PCS.Number(value) and value>=0 and value<=1000000 and value==math.floor(value) then return string.format("%.0f",value) end
end

-- Preserve the existing calibration metadata for a future supported source.
-- A numeric Z return alone is not proof of a functioning height API.
function PCS.CleanAltitudeSettings(db)
    local clean={}
    if PCS.CatalogPublicTable(db.altitudeCalibration) then
        local count=0
        for key,entry in pairs(db.altitudeCalibration) do
            if PCS.CatalogText(key) and #key<=7 and MapKey(tonumber(key))==key and
                PCS.CatalogPublicTable(entry) and Height(entry.zero) then
                clean[key]={zero=entry.zero,zone=PCS.CatalogText(entry.zone)}
                if PCS.Number(entry.stamp) and entry.stamp>0 then clean[key].stamp=entry.stamp end
                count=count+1;if count>=64 then break end
            end
        end
    end
    db.altitudeCalibration=clean
end

function PCS.RebaseAltitude() end
function PCS.AltitudeRaw() return nil end

function PCS.FormatAltitude(yards)
    if not PCS.Number(yards) then return "--" end
    local metric=PCS.db.distanceUnits=="metric"
    local value=yards*(metric and 0.9144 or 3)
    local decimals=PCS.db.distanceDecimals and 1 or 0
    if math.abs(value)<(decimals==1 and 0.05 or 0.5) then value=0 end
    return PCS.FormatNumber(value,decimals)..(metric and " M" or " Ft")
end

function PCS.PollAltitude()
    if PCS.altitudeCurrent~=nil or PCS.altitudeStatus~=reason then
        PCS.altitudeCurrent=nil;PCS.altitudeStatus=reason
        PCS.FeedMarkRow("currentAltitude");PCS.FeedMarkRow("averageAltitude")
    end
    if PCS.PollAltitudeProbe then PCS.PollAltitudeProbe() end
end

function PCS.CalibrateAltitude()
    PCS.PollAltitude()
    return nil,"Calibration unchanged. "..reason.." Existing stats and saved records are preserved."
end

function PCS.AltitudeStatusText()
    local text=reason
    local position=PCS.CatalogCall(UnitPosition,"player")
    local raw=position and position[3]
    local map=position and MapKey(position[4])
    return text.." Raw Z: "..(Height(raw) and PCS.FormatNumber(raw,3) or "unavailable")..
        "; world map: "..(map or "unavailable")..". Raw coordinates are diagnostic only."
end

function PCS.AltitudeDetail(id,scope)
    local data=(scope or PCS.db).catalog
    local text=reason.." This is an unsupported measurement, not data desync, so it does not turn yellow or trigger automatic Reset."
    if data and (data.maps.altitude or data.snap.altitudeZ~=nil) then
        text=text.." The earlier altitude record is retained unchanged, but its height source was not validated and it is not displayed as a reliable altitude or average."
    end
    return text.." Sea-level calibration values are retained. Recalibration cannot repair data that never contained a real vertical coordinate. /pcs altitude status displays the raw source for diagnosis. /pcs altitude probe jump 15 records an experimental movement test; /pcs altitude report copies the results. Probe residuals are hypotheses, never permanent altitude values."
end

function PCS.AltitudeEvent() PCS.PollAltitude() end
function PCS.InitializeAltitude()
    if PCS.InitializeAltitudeProbe then PCS.InitializeAltitudeProbe() end
    PCS.PollAltitude()
end
