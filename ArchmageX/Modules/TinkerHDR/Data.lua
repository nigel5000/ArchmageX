local ADDON, _AMX = ...; local T = _AMX and _AMX.Module and _AMX.Module("TinkerHDR") or _AMX
local floor = math.floor

T.title = "TinkerHDR"
T.version = "0.1.6"

T.IMPACT_META = {
    low  = { key = "low",  label = "Low Impact",    short = "Low Impact",  hex = "|cff2cd878", color = { 0.173, 0.847, 0.471, 0.96 } },
    med  = { key = "med",  label = "Medium Impact", short = "Med Impact",  hex = "|cfff5b82e", color = { 0.961, 0.722, 0.180, 0.96 } },
    high = { key = "high", label = "High Impact",   short = "High Impact", hex = "|cfff03838", color = { 0.941, 0.220, 0.220, 0.96 } },
}

function T.GetImpactMeta(def)
    local key = (type(def) == "table" and def.impact) or "low"
    return T.IMPACT_META[key] or T.IMPACT_META.low
end

-- WoW Forever (1.60.1) capital city uiMapIDs and zone names for City Mode
T.CAPITAL_MAP_IDS = {
    [1453] = "Stormwind City",
    [1454] = "Orgrimmar",
    [1455] = "Ironforge",
    [1456] = "Thunder Bluff",
    [1457] = "Darnassus",
    [1458] = "Undercity",
}

T.CAPITAL_ZONE_NAMES = {
    ["stormwind city"] = "Stormwind City",
    ["ironforge"] = "Ironforge",
    ["darnassus"] = "Darnassus",
    ["orgrimmar"] = "Orgrimmar",
    ["undercity"] = "Undercity",
    ["thunder bluff"] = "Thunder Bluff",
    ["silvermoon city"] = "Silvermoon City",
    ["the exodar"] = "The Exodar",
    ["shattrath city"] = "Shattrath City",
    ["dalaran"] = "Dalaran",
}

T.CONFLICT_ADDONS = {
    "BeyondMax",
    "KelaGraphics",
    "UltraGfx",
    "CVARs",
}

-- Safety blocklist: ray-traced shadows, VRS, and RenderFormat (managed
-- internally by the engine for HDR / linear lighting).
-- bloomUserMult is allowed only in [0, 1] and is hard-clamped in WriteRaw
-- because values above 1 can crash the client.
function T.IsBlockedCVar(name)
    if type(name) ~= "string" or name == "" then return true end
    local norm = name:lower():gsub("^raid", "")
    return norm == "shadowrt"
        or norm:find("^vrs") ~= nil
        or norm == "renderformat"
end

-- Relational safety pairs enforced independently on base and RAID twin CVars.
T.RELATIONAL_PAIRS = {
    {
        low = "horizonStart",
        high = "horizonClip",
        cap = function(hi) return floor(hi * 0.9 / 100) * 100 end,
        note = "Distance Haze Start was kept below Horizon Fog Ceiling so atmospheric haze stays intact.",
    },
    {
        low = "groundEffectFade",
        high = "groundEffectDist",
        cap = function(hi) return hi - 10 end,
    },
}

local function Slider(cvar, label, lo, hi, step, extra)
    local d = extra or {}
    d.cvar = cvar
    d.label = label
    d.kind = "slider"
    d.lo = lo
    d.hi = hi
    d.step = step or 1
    return d
end

local function Toggle(cvar, label, extra)
    local d = extra or {}
    d.cvar = cvar
    d.label = label
    d.kind = "toggle"
    d.lo = 0
    d.hi = 1
    d.step = 1
    return d
end

local function Choice(cvar, label, choices, extra)
    local d = extra or {}
    d.cvar = cvar
    d.label = label
    d.kind = "choice"
    d.choices = choices
    d.lo = choices[1][1]
    d.hi = choices[#choices][1]
    d.step = 1
    return d
end

T.CATEGORIES = {
    {
        key = "hdr",
        title = "HDR & Display",
        short = "HDR & Display",
        info = "Requires Windows HDR enabled. Restart WoW once if HDR output does not engage immediately.",
        items = {
            Toggle("HDROutput", "Enable HDR Output", {
                impact = "low",
                noRaid = true,
                tip = "Enables high dynamic range output when Windows HDR is active on your display.",
            }),
            Slider("HDRBrightness", "SDR Paper White", 80, 1000, 10, {
                impact = "low",
                noRaid = true,
                fineStep = 1,
                unit = " nits",
                companion = { "useHDRBrightness", 1 },
                tip = "Reference white luminance for normal scenes and UI (200-300 nits is typical; Windows default 203 is preserved until edited). Hold Shift on -/+ for 1 nit steps.",
            }),
            Slider("HDRPeakBrightness", "Peak Luminance", 400, 4000, 10, {
                impact = "low",
                noRaid = true,
                fineStep = 10,
                unit = " nits",
                companion = { "useHDRPeakBrightness", 1 },
                tip = "Your display's calibrated peak brightness from its spec sheet or the Windows HDR Calibration app.",
            }),
            Slider("HDRFactor", "Specular Highlight Boost", 0, 4, 0.05, {
                impact = "low",
                noRaid = true,
                tip = "How far bright lights, sun reflections, and spell highlights can push above paper white (clamped to peak luminance).",
            }),
            Toggle("useHDRBrightness", "Manual Paper White Override", {
                impact = "low",
                noRaid = true,
                tip = "Off lets Windows supply SDR paper white automatically.",
            }),
            Toggle("useHDRPeakBrightness", "Manual Peak Luminance Override", {
                impact = "low",
                noRaid = true,
                tip = "Off lets Windows supply monitor peak luminance automatically.",
            }),
            Slider("RenderScale", "Internal Render Scale", 0.5, 2.0, 0.05, {
                impact = "high",
                noRaid = true,
                format = "pct",
                tip = "Supersample above 100% for sharper edges or downscale below 100% for extra frame rate.",
            }),
            Choice("LowLatencyMode", "Low-Latency Frame Queue", {
                { 0, "Off" },
                { 1, "Built-in" },
                { 2, "Reflex" },
                { 3, "Boost" },
            }, {
                impact = "low",
                noRaid = true,
                tip = "Reduces render queue input latency (NVIDIA Reflex / Reflex + Boost on supported GPUs).",
            }),
            Slider("Contrast", "Display Contrast", 0, 100, 1, {
                impact = "low",
                noRaid = true,
                unit = "%",
                tip = "Overall scene contrast curve (50% is the native neutral baseline).",
            }),
            Slider("Brightness", "Display Brightness", 0, 100, 1, {
                impact = "low",
                noRaid = true,
                unit = "%",
                tip = "Overall display black-level brightness offset (50% is neutral).",
            }),
            Slider("Gamma", "Display Gamma", 0.3, 2.8, 0.05, {
                impact = "low",
                noRaid = true,
                tip = "Midtone gamma transfer curve (1.0 is neutral).",
            }),
        },
    },
    {
        key = "atmosphere",
        title = "Sky & Atmosphere",
        short = "Sky & Atmosphere",
        info = "Controls atmospheric haze boundaries, volumetric fog compute quality, god rays, and weather.",
        items = {
            Slider("horizonStart", "Distance Haze Start", 100, 10000, 100, {
                impact = "low",
                tip = "Distance where atmospheric haze begins. Automatically kept below Horizon Fog Ceiling so fog remains visible.",
            }),
            Slider("horizonClip", "Horizon Fog Ceiling", 1000, 15000, 250, {
                impact = "med",
                tip = "Distance where horizon fog reaches full opacity. Preset 10 is roughly 10000; higher values thin distant haze.",
            }),
            Choice("volumeFog", "Volumetric Fog Quality", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "High" },
                { 3, "Ultra" },
            }, {
                impact = "high",
                raidCvar = "RAIDVolumeFog",
                tip = "Controls 3D volumetric fog rendering (0 disables volumetric fog).",
            }),
            Choice("volumeFogLevel", "Volumetric Fog Compute Tier", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "Good" },
                { 3, "High" },
                { 4, "Ultra" },
            }, {
                impact = "high",
                raidCvar = "RAIDVolumeFogLevel",
                tip = "Sets the compute resolution tier for volumetric fog scattering.",
            }),
            Choice("sunShafts", "Solar Shafts (God Rays)", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "High" },
            }, {
                impact = "med",
                tip = "Controls sunbeam light shafts and glare across terrain and foliage.",
            }),
            Choice("weatherDensity", "Precipitation Intensity", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "Med" },
                { 3, "High" },
            }, {
                impact = "low",
                tip = "Controls density of rain, snow, and sandstorm particles.",
            }),
            Toggle("particulatesEnabled", "Ambient Floating Dust & Embers", {
                impact = "low",
                tip = "Enables ambient floating dust motes, pollen, and embers in zones.",
            }),
        },
    },
    {
        key = "horizon",
        title = "Horizon & LOD",
        short = "Horizon & LOD",
        info = "Fine-tunes world clip distance, terrain/building LOD transitions, and small-object culling.",
        items = {
            Slider("farclip", "World Clip Plane Distance", 500, 50000, 250, {
                impact = "high",
                fineStep = 100,
                tip = "Maximum world geometry view distance. Preset 10 is around 10000; values above 20000 add steep GPU cost on older cards.",
            }),
            Slider("terrainLodDist", "Terrain Mesh Detail Range", 100, 2000, 25, {
                impact = "med",
                tip = "Distance at which high-resolution terrain geometry simplifies.",
            }),
            Slider("wmoLodDist", "Architecture LOD Range", 100, 3000, 50, {
                impact = "high",
                tip = "Distance at which world structures (WMOs) step down in mesh detail.",
            }),
            Slider("wmoLodDistScale", "Architecture LOD Multiplier", 0.5, 5.0, 0.1, {
                impact = "high",
                tip = "Global multiplier for structure level-of-detail transition distances.",
            }),
            Slider("wmoDoodadDist", "Interior & Building Props Range", 100, 3000, 50, {
                impact = "med",
                tip = "Draw distance for props and furnishings attached to buildings.",
            }),
            Slider("entityLodDist", "Actor & Creature Detail Range", 1, 300, 1, {
                impact = "high",
                tip = "Distance at which character and creature models preserve full detail.",
            }),
            Slider("doodadLodScale", "World Scenery Prop Scale", 25, 500, 5, {
                impact = "high",
                tip = "Detail distance scale for trees, rocks, fences, and outdoor scenery props.",
            }),
            Slider("lodObjectFadeScale", "Object Fade-In Scale", 25, 500, 5, {
                impact = "med",
                tip = "Controls how far out distant world objects begin fading into view.",
            }),
            Slider("lodObjectCullSize", "Small-Object Cull Threshold", 0, 40, 1, {
                impact = "med",
                lowerIsBetter = true,
                tip = "Pixel size threshold below which small distant objects are culled (lower keeps more tiny details).",
            }),
            Slider("lodObjectMinSize", "Minimum Rendered Object Size", 0, 40, 1, {
                impact = "med",
                lowerIsBetter = true,
                tip = "Minimum projected size for distant LOD objects (lower preserves more detail).",
            }),
            Slider("entityShadowFadeScale", "Actor Shadow Fade Distance", 5, 200, 5, {
                impact = "med",
                tip = "Controls how far away unit and creature shadows remain visible.",
            }),
        },
    },
    {
        key = "foliage",
        title = "Foliage & Flora",
        short = "Foliage & Flora",
        info = "Controls grass, flowers, and ground-clutter density and fade distances.",
        items = {
            Slider("groundEffectDensity", "Ground Clutter Density", 16, 256, 8, {
                impact = "high",
                tip = "Number of grass tufts and ground clutter meshes per terrain patch (client accepts 16-256).",
            }),
            Slider("groundEffectDist", "Ground Clutter Draw Range", 50, 1500, 10, {
                impact = "high",
                tip = "Maximum distance at which ground clutter renders.",
            }),
            Slider("groundEffectFade", "Ground Clutter Fade Start", 0, 1500, 10, {
                impact = "low",
                tip = "Distance where ground clutter begins fading out. Automatically kept below Ground Clutter Draw Range.",
            }),
        },
    },
    {
        key = "lighting",
        title = "Illumination & Shadows",
        short = "Illumination & Shadows",
        info = "Ray-traced shadows (shadowrt) and VRS are intentionally left to WoW's graphics menu.",
        items = {
            Slider("maxLightCount", "Max Simultaneous Point Lights", 1, 32, 1, {
                impact = "med",
                tip = "Maximum number of dynamic point lights active at once.",
            }),
            Slider("maxLightDist", "Dynamic Light Reach", 50, 5000, 50, {
                impact = "low",
                tip = "Maximum distance at which dynamic world lights are evaluated.",
            }),
            Choice("giQuality", "Global Illumination Tier", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "Med" },
                { 3, "High" },
                { 4, "Ultra" },
            }, {
                impact = "high",
                tip = "Indirect bounce lighting quality tier (WoW Forever supports 0-4).",
            }),
            Choice("SSAO", "Screen-Space Ambient Occlusion", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "Good" },
                { 3, "High" },
                { 4, "Ultra" },
            }, {
                impact = "high",
                tip = "Contact shadow darkening in crevices. If the client clamps 0/1 back to 2, disable SSAO in WoW's Graphics menu.",
            }),
            Slider("specular", "Surface Specular Intensity", 0, 1, 0.05, {
                impact = "low",
                tip = "Controls metallic and wet surface specular highlight strength.",
            }),
            Choice("shadowMode", "Shadow Rendering Tier", {
                { 0, "Blob" },
                { 1, "Low" },
                { 2, "Fair" },
                { 3, "High" },
                { 4, "Ultra" },
            }, {
                impact = "high",
                tip = "Overall shadow rendering mode from simple ground blobs (0) to full directional shadows (4).",
            }),
            Choice("shadowTextureSize", "Shadow Map Atlas Resolution", {
                { 512, "512" },
                { 1024, "1024" },
                { 2048, "2048" },
            }, {
                impact = "high",
                tip = "Exact power-of-two shadow map resolution (2048 is the client maximum; discrete steps prevent slider rounding).",
            }),
            Choice("shadowNumCascades", "Shadow Frustum Cascades", {
                { 1, "1" },
                { 2, "2" },
                { 3, "3" },
                { 4, "4" },
            }, {
                impact = "high",
                tip = "Number of cascaded shadow map splits across camera depth.",
            }),
            Toggle("shadowSoft", "Soft Shadow Filtering", {
                impact = "med",
                tip = "Smooths jagged shadow edges with soft penumbra filtering.",
            }),
            Toggle("shadowBlendCascades", "Smooth Cascade Transitions", {
                impact = "low",
                tip = "Blends seams between neighboring shadow map cascades.",
            }),
        },
    },
    {
        key = "effects",
        title = "Fluids, FX & Physics",
        short = "Fluids, FX & Physics",
        info = "Controls liquid shaders, reflections, particle budgets, spell density, and cloth physics.",
        items = {
            Choice("waterDetail", "Liquid Surface Detail", {
                { 0, "Low" },
                { 1, "Fair" },
                { 2, "Good" },
                { 3, "Ultra" },
            }, {
                impact = "high",
                raidCvar = "RAIDWaterDetail",
                tip = "Water surface shader quality and shoreline detail.",
            }),
            Choice("pbrLiquidDetail", "PBR Liquid Shader Tier", {
                { 0, "Off" },
                { 1, "Good" },
                { 2, "Ultra" },
            }, {
                impact = "med",
                tip = "Physically-based liquid lighting and Fresnel reflections tier.",
            }),
            Choice("rippleDetail", "Liquid Ripple Simulation", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "High" },
            }, {
                impact = "low",
                tip = "Interactive ripples created by characters and objects in water.",
            }),
            Choice("reflectionMode", "World Reflection Mode", {
                { 0, "Terrain" },
                { 1, "Static" },
                { 2, "Dynamic" },
                { 3, "Full" },
            }, {
                impact = "high",
                tip = "Controls what world geometry reflects on water surfaces.",
            }),
            Choice("refraction", "Underwater Refraction", {
                { 0, "Off" },
                { 1, "Low" },
                { 2, "High" },
            }, {
                impact = "med",
                tip = "Controls light distortion visible beneath water surfaces.",
            }),
            Slider("particleDensity", "Spell & World Particle Budget", 10, 100, 5, {
                impact = "high",
                unit = "%",
                tip = "Percentage of spell and environmental particles rendered.",
            }),
            Slider("particleMTDensity", "Multithreaded Particle Budget", 10, 100, 5, {
                impact = "med",
                unit = "%",
                tip = "Percentage of worker-thread particle emitters rendered.",
            }),
            Choice("graphicsSpellDensity", "Spell Density Mode", {
                { 0, "Essential" },
                { 1, "Reduced" },
                { 2, "All" },
            }, {
                impact = "med",
                raidCvar = "raidGraphicsSpellDensity",
                tip = "Controls how many non-essential ally spell effects are shown.",
            }),
            Toggle("projectedTextures", "Ground Spell Decals", {
                impact = "low",
                tip = "Renders projected ground textures for AoE rings and spell effects.",
            }),
            Choice("physicsLevel", "Cloth & Prop Physics", {
                { 0, "None" },
                { 1, "Player" },
                { 2, "All" },
            }, {
                impact = "low",
                tip = "Controls physical cloth, cape, and hanging prop interaction.",
            }),
        },
    },
    {
        key = "surface",
        title = "Surface & Post-FX",
        short = "Surface & Post-FX",
        info = "Controls anisotropic filtering, texture mip bias, selection outlines, sharpening, and screen post-FX.",
        items = {
            Choice("textureFilteringMode", "Anisotropic Filtering", {
                { 0, "Bi" },
                { 1, "Tri" },
                { 2, "2x" },
                { 3, "4x" },
                { 4, "8x" },
                { 5, "16x" },
            }, {
                impact = "low",
                tip = "Improves oblique ground and wall texture sharpness (5 = 16x Anisotropic).",
            }),
            Choice("worldBaseMip", "World Texture Mip", {
                { 0, "Full" },
                { 1, "High" },
                { 2, "Med" },
                { 3, "Low" },
            }, {
                impact = "low",
                lowerIsBetter = true,
                tip = "World texture mipmap reduction level (0 = full native resolution).",
            }),
            Choice("terrainMipLevel", "Terrain Texture Mip", {
                { 0, "Full" },
                { 1, "Half" },
            }, {
                impact = "low",
                lowerIsBetter = true,
                tip = "Terrain texture mipmap reduction level (0 = full native resolution).",
            }),
            Choice("OutlineEngineMode", "Selection Outline Shader", {
                { 0, "Off" },
                { 1, "Good" },
                { 2, "High" },
            }, {
                impact = "med",
                tip = "Quality of mouseover, target, and quest-objective silhouette outlines.",
            }),
            Slider("ResampleSharpness", "FSR Image Sharpening", 0, 2, 0.1, {
                impact = "low",
                noRaid = true,
                tip = "FidelityFX CAS sharpening strength (0 disables extra sharpening).",
            }),
            Toggle("ffxGlow", "Fullscreen Bloom & Glow", {
                impact = "low",
                noRaid = true,
                tip = "Enables classic fullscreen bloom and glow post-processing.",
            }),
            Slider("bloomUserMult", "Bloom Intensity", 0, 1, 0.1, {
                impact = "low",
                noRaid = true,
                tip = "Post-processing bloom intensity multiplier (0 = off, 1 = full native intensity; hard-clamped to 0-1 for client stability).",
            }),
            Toggle("ffxDeath", "Spirit-World Desaturation", {
                impact = "low",
                noRaid = true,
                tip = "Enables the ghostly desaturated screen effect while dead.",
            }),
            Toggle("ffxNether", "Arcane Screen Vignette", {
                impact = "low",
                noRaid = true,
                tip = "Enables fullscreen vignette effects during invisibility or arcane phases.",
            }),
        },
    },
}

T.DEFS = {}
T.CATEGORY_BY_KEY = {}
T.RAID_TO_BASE = {}

function T.GetRaidCVar(def)
    if not def or def.noRaid then return nil end
    return def.raidCvar or ("RAID" .. def.cvar)
end

for _, cat in ipairs(T.CATEGORIES) do
    T.CATEGORY_BY_KEY[cat.key] = cat
    for _, def in ipairs(cat.items) do
        def.category = cat.key
        T.DEFS[def.cvar] = def
        local rname = T.GetRaidCVar(def)
        if rname then
            T.RAID_TO_BASE[rname] = def.cvar
            T.RAID_TO_BASE[rname:lower()] = def.cvar
        end
    end
end

function T.BaseCVar(name)
    if type(name) ~= "string" then return nil end
    if T.DEFS[name] then return name end
    local mapped = T.RAID_TO_BASE[name] or T.RAID_TO_BASE[name:lower()]
    if mapped then return mapped end
    if name:sub(1, 4):upper() == "RAID" then
        local tail = name:sub(5)
        if T.DEFS[tail] then return tail end
    end
    return nil
end

function T.CategoryHasRaidCVars(catKey)
    local cat = T.CATEGORY_BY_KEY[catKey]
    if not cat then return false end
    for _, def in ipairs(cat.items) do
        if not T.IsBlockedCVar(def.cvar) and T.GetRaidCVar(def) ~= nil then
            return true
        end
    end
    return false
end
