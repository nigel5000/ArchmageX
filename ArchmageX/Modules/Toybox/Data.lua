local _, _AMX = ...; local T = _AMX and _AMX.Module and _AMX.Module("Toybox") or _AMX

T.TOYS = {
    {
        id = "nostalgic_jumps",
        name = "Nostalgic Jumps",
        shortDesc = "Retro jump SFX",
        tagline = "Classic retro jump sound effects",
        description = "Plays a nostalgic jump sound every time you leap - with optional spatialized jump audio for nearby ArchmageX players.",
        icon = "Interface\\Icons\\Ability_Rogue_Sprint",
    },
}

T.PITCH_SUFFIXES = { "_pm2", "_pm1", "", "_pp1", "_pp2" }

T.JUMP_SOUNDS = {
    {
        id = "nostalgic_jump_1",
        label = "Nostalgic Jump 1 - 100% Volume",
        selfFile = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1\\self.ogg",
        spatialPrefix = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1\\",
        hasPitchVariants = true,
    },
    {
        id = "nostalgic_jump_1_75",
        label = "Nostalgic Jump 1 - 75% Volume",
        selfFile = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1_75\\self.ogg",
        spatialPrefix = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1_75\\",
        hasPitchVariants = true,
    },
    {
        id = "nostalgic_jump_1_50",
        label = "Nostalgic Jump 1 - 50% Volume",
        selfFile = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1_50\\self.ogg",
        spatialPrefix = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1_50\\",
        hasPitchVariants = true,
    },
    {
        id = "nostalgic_jump_1_25",
        label = "Nostalgic Jump 1 - 25% Volume",
        selfFile = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1_25\\self.ogg",
        spatialPrefix = "Interface\\AddOns\\ArchmageX\\Modules\\Toybox\\Sounds\\NostalgicJump1_25\\",
        hasPitchVariants = true,
    },
}

T.MOUNTED_JUMP_SOUNDS = {
    {
        id = "coming_soon",
        label = "Coming Soon!",
        selfFile = nil,
        spatialPrefix = nil,
        placeholder = true,
    },
}

T.AUDIO_CHANNELS = {
    { id = "SFX",    label = "SFX" },
    { id = "Master", label = "Master" },
    { id = "Dialog", label = "Dialog" },
}

function T.GetSoundById(id)
    if type(id) == "string" then
        for _, s in ipairs(T.JUMP_SOUNDS) do
            if s.id == id then return s end
        end
    end
    return T.JUMP_SOUNDS[1]
end

function T.GetMountedSoundById(id)
    if type(id) == "string" then
        for _, s in ipairs(T.MOUNTED_JUMP_SOUNDS) do
            if s.id == id then return s end
        end
    end
    return T.MOUNTED_JUMP_SOUNDS[1]
end

function T.FindExactSoundById(id)
    if type(id) == "string" then
        for _, s in ipairs(T.JUMP_SOUNDS) do
            if s.id == id then return s end
        end
        for _, s in ipairs(T.MOUNTED_JUMP_SOUNDS) do
            if s.id == id then return s end
        end
    end
    return nil
end

function T.ResolveSoundPath(sound, variant, pitchSuffix)
    if type(sound) ~= "table" then return nil end
    local suffix = (sound.hasPitchVariants and type(pitchSuffix) == "string") and pitchSuffix or ""
    if not variant or variant == "self" then
        if type(sound.selfFile) ~= "string" or sound.selfFile == "" then return nil end
        if suffix == "" then return sound.selfFile end
        return (sound.selfFile:gsub("%.ogg$", suffix .. ".ogg"))
    end
    if type(sound.spatialPrefix) ~= "string" or sound.spatialPrefix == "" then return nil end
    return sound.spatialPrefix .. variant .. suffix .. ".ogg"
end

function T.GetToyById(id)
    if type(id) == "string" then
        for _, toy in ipairs(T.TOYS) do
            if toy.id == id then return toy end
        end
    end
    return T.TOYS[1]
end
