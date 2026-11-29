-- Independent game-settings profile with JSON save/load.
local file = {priority = 51}

Settings = {}

local SETTINGS_VERSION = 1
local SETTINGS_PATH = "settings.json"

local SSAO_PRESETS = {
    ["AO Off"] = true,
    ["Very Low"] = true,
    ["Low"] = true,
    ["Medium"] = true,
    ["High"] = true,
    ["Ultra"] = true,
}

local SSAO_PRESET_ORDER = {
    "AO Off",
    "Very Low",
    "Low",
    "Medium",
    "High",
    "Ultra",
}


--- Returns default values for the independent settings profile.
function Settings.getDefaults(self)
    return {
        version = SETTINGS_VERSION,
        language = 1,
        fullscreen = lw.getFullscreen(),
        maxFPS = 60,
        vsync = true,
        masterVolume = .5,
        musicVolume = .5,
        aimSensitivity = 0.25,
        fieldOfView = 90,
        lighting = true,
        fog = true,
        fxaa = true,
        ssao = true,
        bloom = true,
        normalMapping = true,
        ssaoPreset = "Medium",
    }
end


--- Creates the settings singleton and starts with default values.
function Settings:new()
    local inst = Class:init(Settings)
    inst.location = SETTINGS_PATH
    inst.data = inst:getDefaults()

    return inst
end


--- Loads and validates values from the independent JSON settings profile.
function Settings.load(self)
    local contents = lf.read(self.location)

    if not contents then
        self.data = self:getDefaults()
        self:save()
        return true
    end

    local decodedOk, decoded = pcall(JsonLib.decode, contents)
    if not decodedOk or type(decoded) ~= "table" or decoded.version ~= SETTINGS_VERSION then
        self.data = self:getDefaults()
        self:save()
        return false
    end

    local defaults = self:getDefaults()
    for key, defaultValue in pairs(defaults) do
        local value = decoded[key]

        if type(value) == type(defaultValue) then
            self.data[key] = value
        end
    end

    self.data.fullscreen = self.data.fullscreen == true
    self.data.vsync = self.data.vsync == true
    self.data.maxFPS = max(30, min(240, floor(tonumber(self.data.maxFPS) or 60)))
    self.data.masterVolume = max(0, min(1, tonumber(self.data.masterVolume) or .5))
    self.data.musicVolume = max(0, min(1, tonumber(self.data.musicVolume) or .5))
    self.data.aimSensitivity = max(.05, min(.5, tonumber(self.data.aimSensitivity) or .25))
    self.data.fieldOfView = max(60, min(120, floor(tonumber(self.data.fieldOfView) or 90)))
    self.data.language = max(1, min(#t.language_name, tonumber(self.data.language) or 1))
    if not SSAO_PRESETS[self.data.ssaoPreset] then
        self.data.ssaoPreset = "Medium"
    end
    self.data.version = SETTINGS_VERSION
    print_log("Settings loaded: " .. self.location)

    self:save()

    return true
end


--- Writes the independent JSON settings profile.
function Settings.save(self)
    local encodedOk, encoded = pcall(JsonLib.encode, self.data)
    if not encodedOk then
        print_log("Cannot encode settings file: " .. tostring(encoded))
        return false
    end

    if not lf.write(self.location, encoded) then
        print_log("Cannot write settings file: " .. self.location)
        return false
    end

    print_log("Game settings saved: " .. self.location)
    return true
end


--- Updates menu slider and button state after settings are loaded.
function Settings.syncMenu(self)
    if not menu_settings or not menu_settings.elements then
        return
    end

    local elements = menu_settings.elements

    if elements.maxFpsSlider then
        elements.maxFpsSlider.value = max(0, min(1, (self.data.maxFPS - 30) / (240 - 30)))
    end
    if elements.masterVolumeSlider then
        elements.masterVolumeSlider.value = self.data.masterVolume
    end
    if elements.musicVolumeSlider then
        elements.musicVolumeSlider.value = self.data.musicVolume
    end
    if elements.aimSensitivitySlider then
        local minSensitivity = elements.aimSensitivitySlider.minValue or .05
        local maxSensitivity = elements.aimSensitivitySlider.maxValue or .5
        elements.aimSensitivitySlider.value = max(0, min(1,
            (self.data.aimSensitivity - minSensitivity) / (maxSensitivity - minSensitivity)))
    end
    if elements.fieldOfViewSlider then
        elements.fieldOfViewSlider.value = max(0, min(1,
            (self.data.fieldOfView - 60) / (120 - 60)))
    end
    if elements.ssaoPresetSlider then
        local presetIndex = 3
        for i, presetName in ipairs(SSAO_PRESET_ORDER) do
            if presetName == self.data.ssaoPreset then
                presetIndex = i - 1
                break
            end
        end
        elements.ssaoPresetSlider.value = presetIndex / 5
    end
end


--- Keeps updates fixed while assigning frame pacing to either VSync or Tick.
function Settings.applyFramePacing(self)
    Tick.rate = 1 / 60

    if self.data.vsync then
        Tick.framerate = nil
    else
        Tick.framerate = self.data.maxFPS
    end
end


--- Applies the configured camera field of view.
function Settings.applyFieldOfView(self)
    local fov = rad(max(60, min(120, tonumber(self.data.fieldOfView) or 90)))

    if Player then
        Player.cam.fov = fov
    end

    g3d.camera.fov = fov
    g3d.camera.updateProjectionMatrix()
end


--- Applies the independent profile to all runtime subsystems.
function Settings.apply(self)
    lw.setFullscreen(self.data.fullscreen)
    lw.setVSync(self.data.vsync and 1 or 0)
    vsync_enabled = self.data.vsync
    self:applyFramePacing()

    Screen:setCanvas()

    la.setVolume(self.data.masterVolume)

    MusicPlayer:setVolume(self.data.musicVolume)

    Controller:setAimSensitivity(self.data.aimSensitivity)
    self:applyFieldOfView()

    language = self.data.language

    lighting_enabled = self.data.lighting
    fog_enabled = self.data.fog
    FXAA_enabled = self.data.fxaa
    SSAO_enabled = self.data.ssao
    bloom_enabled = self.data.bloom
    normal_mapping_enabled = self.data.normalMapping

    Lighting.shader:send("fogDensity", fog_enabled and FOG_DENSITY or 0)

    SSAO:setPreset(self.data.ssaoPreset, true)
    SSAO:checkBuffers()
    SSAO:invalidate()

    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)

    self:syncMenu()
end


--- Stores and saves a setting by its profile key.
function Settings.setValue(self, key, value)
    if self.data[key] == nil then
        return false
    end

    if self.data[key] == value then
        return true
    end

    self.data[key] = value
    return self:save()
end


--- Stores and saves the fullscreen setting.
function Settings.setFullscreen(self, value)
    return self:setValue("fullscreen", value)
end


--- Stores and saves the maximum frame rate.
function Settings.setMaxFPS(self, value)
    value = max(30, min(240, floor(tonumber(value) or 60)))
    local saved = self:setValue("maxFPS", value)
    self:applyFramePacing()
    return saved
end


--- Stores and saves the vertical synchronization setting.
function Settings.setVSync(self, value)
    if type(value) ~= "boolean" then
        return false
    end

    lw.setVSync(value and 1 or 0)
    vsync_enabled = value
    local saved = self:setValue("vsync", value)
    self:applyFramePacing()
    return saved
end


--- Stores and saves the master audio volume.
function Settings.setMasterVolume(self, value)
    value = max(0, min(1, tonumber(value) or .5))
    return self:setValue("masterVolume", value)
end


--- Stores and saves the background music volume.
function Settings.setMusicVolume(self, value)
    value = max(0, min(1, tonumber(value) or .5))
    return self:setValue("musicVolume", value)
end


--- Stores and saves the mouse aim sensitivity.
function Settings.setAimSensitivity(self, value)
    value = max(.05, min(.5, tonumber(value) or .25))
    return self:setValue("aimSensitivity", value)
end


--- Stores and applies the camera field of view in degrees.
function Settings.setFieldOfView(self, value)
    value = max(60, min(120, floor(tonumber(value) or 90)))
    local saved = self:setValue("fieldOfView", value)
    if saved then
        self:applyFieldOfView()
    end
    return saved
end


--- Stores and saves the interface language.
function Settings.setLanguage(self, value)
    value = max(1, min(#t.language_name, tonumber(value) or 1))
    return self:setValue("language", value)
end


--- Stores and saves the SSAO quality preset.
function Settings.setSSAOPreset(self, value)
    if not SSAO_PRESETS[value] then
        return false
    end

    return self:setValue("ssaoPreset", value)
end


--- Stores and saves a boolean visual-rendering setting.
function Settings.setVisualSetting(self, key, value)
    if self.data[key] == nil or type(value) ~= "boolean" then
        return false
    end

    return self:setValue(key, value)
end


--- Initializes the settings singleton after the runtime subsystems.
function file:init()
    Settings = Settings:new()
    Settings:load()
    Settings:apply()
end


return file
