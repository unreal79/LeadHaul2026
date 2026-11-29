-- Settings menu: audio, video, aim, language, and SSAO controls.
local file = {priority = 15}

settingsReturnState = "mainmenu"


--- Toggles fullscreen mode on or off.
local function toggleFullscreen()
    lw.setFullscreen(not lw.getFullscreen())
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
    Settings:setFullscreen(lw.getFullscreen())
end


--- Returns to the menu from which settings were opened.
local function returnToPreviousMenu()
    Game.state = settingsReturnState or "mainmenu"
    if Game.state == "paused" then
        Player:parentCamera()
        g3d.resetInterpolation()
    end
end


--- Sets the global Love2D audio volume.
local function setAudioVolume(volume)
    la.setVolume(volume)
    Settings:setMasterVolume(volume)
end


--- Sets the background music volume.
local function setMusicVolume(volume)
    MusicPlayer:setVolume(volume)
    Settings:setMusicVolume(volume)
end


--- Adjusts the mouse aim sensitivity multiplier.
local function setAimSensitivity(sensitivity)
    Controller:setAimSensitivity(sensitivity)
    Settings:setAimSensitivity(sensitivity)
end


--- Applies the camera field of view in degrees.
local function setFieldOfView(fieldOfView)
    Settings:setFieldOfView(fieldOfView)
end


--- Sets the maximum frame rate.
local function setMaxFPS(fps)
    fps = max(30, min(240, floor(fps or 60)))
    Settings:setMaxFPS(fps)
end


--- Toggles vertical synchronization.
local function toggleVSync()
    local enabled = not Settings.data.vsync
    Settings:setVSync(enabled)
end


--- Toggles a boolean rendering setting and saves it.
local function toggleVisualSetting(key, enabled, message)
    _G[enabled] = not _G[enabled]
    print(message .. ": " .. tostring(_G[enabled]))
    Settings:setVisualSetting(key, _G[enabled])
end


--- Toggles lighting.
local function toggleLighting()
    toggleVisualSetting("lighting", "lighting_enabled", "Lighting")
end


--- Toggles fog and updates the shared shader uniform.
local function toggleFog()
    toggleVisualSetting("fog", "fog_enabled", "Fog")
    if Lighting.shader and Lighting.shader:hasUniform("fogDensity") then
        Lighting.shader:send("fogDensity", fog_enabled and FOG_DENSITY or 0)
    end
end


--- Toggles FXAA.
local function toggleFXAA()
    toggleVisualSetting("fxaa", "FXAA_enabled", "FXAA")
end


--- Toggles SSAO and invalidates its buffers.
local function toggleSSAO()
    toggleVisualSetting("ssao", "SSAO_enabled", "SSAO")
    if SSAO then
        SSAO:invalidate()
    end
end


--- Toggles bloom.
local function toggleBloom()
    toggleVisualSetting("bloom", "bloom_enabled", "Bloom")
end


--- Toggles normal mapping.
local function toggleNormalMapping()
    toggleVisualSetting("normalMapping", "normal_mapping_enabled", "Normal mapping")
end


local ssaoPresetNames = {
    "AO Off",
    "Very Low",
    "Low",
    "Medium",
    "High",
    "Ultra",
}

local ssaoPresetLabels = {
    ["AO Off"] = t.ao_off,
    ["Very Low"] = t.ao_very_low,
    ["Low"] = t.ao_low,
    ["Medium"] = t.ao_medium,
    ["High"] = t.ao_high,
    ["Ultra"] = t.ao_ultra,
}


--- Selects an SSAO quality preset by slider position.
local function setSSAOPreset(position)
    position = max(0, min(#ssaoPresetNames - 1,
        floor(tonumber(position or 3) + .5)))
    local presetName = ssaoPresetNames[position + 1]

    if SSAO then
        SSAO:setPreset(presetName, true)
    end
    Settings:setSSAOPreset(presetName)
end


--- Switches between the available interface languages.
local function switchLanguage()
    language = language % #t.language_name + 1
    Settings:setLanguage(language)
end


--- Builds a localized label for a boolean setting.
local function getToggleLabel(labelKey, enabled)
    local stateKey = enabled and t.on or t.off
    return get_localized(labelKey) .. ": " .. get_localized(stateKey)
end


--- Updates dynamic labels and keeps the main-menu camera movement.
local function updateMenu(self)
    if Controller:toggledPause() then
        returnToPreviousMenu()
        return
    end

    Settings:syncMenu()
    self.elements.languageButton.label = get_localized(t.language) .. ": " .. get_localized(t.language_name)
    self.elements.maxFpsSlider.label = get_localized(t.max_fps) .. ": " .. tostring(Settings.data.maxFPS)
    self.elements.fieldOfViewSlider.label = get_localized(t.field_of_view) .. ": " .. tostring(Settings.data.fieldOfView) .. "°"
    self.elements.vsyncButton.label = getToggleLabel(t.vsync, Settings.data.vsync)
    self.elements.lightingButton.label = getToggleLabel(t.lighting, lighting_enabled)
    self.elements.fogButton.label = getToggleLabel(t.fog, fog_enabled)
    self.elements.fxaaButton.label = getToggleLabel(t.fxaa, FXAA_enabled)
    self.elements.ssaoButton.label = getToggleLabel(t.ssao, SSAO_enabled)
    self.elements.bloomButton.label = getToggleLabel(t.bloom, bloom_enabled)
    self.elements.normalMappingButton.label = getToggleLabel(t.normal_mapping, normal_mapping_enabled)

    local presetName = SSAO and SSAO.presetName or Settings.data.ssaoPreset
    self.elements.ssaoPresetSlider.label = get_localized(
        ssaoPresetLabels[presetName] or t.ao_medium)

    if settingsReturnState == "paused" then
        Player:parentCamera()
    else
        menu_main.updateMenu(self)
    end
end


local x = 45
local rightX = 1320
local rightW = 555
local menu = {
    state = "settings",

    elements = {
        MenuText:new(t.settings, {219/255, 244/255, 252/255}, x,30, "left", 0, 1.3,1.3),

        languageButton = MenuButton:new(switchLanguage, get_localized(t.language), x,195),
        MenuButton:new(toggleFullscreen, t.full_screen, x,300),
        maxFpsSlider = MenuSlider:new(setMaxFPS, get_localized(t.max_fps), x,390, nil,nil, 10,60, 30, 240),
        vsyncButton = MenuButton:new(toggleVSync, get_localized(t.vsync), x,480, 600,75),
        masterVolumeSlider = MenuSlider:new(setAudioVolume, t.master_volume, x,570, nil,nil, .05, .5),
        musicVolumeSlider = MenuSlider:new(setMusicVolume, t.music_volume, x,660, nil,nil, .05, .5),
        aimSensitivitySlider = MenuSlider:new(setAimSensitivity, t.aim_sensitivity, x,750, nil,nil, .025, .25, .05, .5),
        fieldOfViewSlider = MenuSlider:new(setFieldOfView, t.field_of_view, x,840, nil,nil, 1,90,60,120),

        lightingButton = MenuButton:new(toggleLighting, "Lighting: On", rightX,240, rightW,75),
        fogButton = MenuButton:new(toggleFog, "Fog: On", rightX,345, rightW,75),
        fxaaButton = MenuButton:new(toggleFXAA, "FXAA: On", rightX,450, rightW,75),
        ssaoButton = MenuButton:new(toggleSSAO, "SSAO: On", rightX,555, rightW,75),
        ssaoPresetSlider = MenuSlider:new(setSSAOPreset, get_localized(t.ao_medium), rightX,660,225,75,1,3,0,5,30,315),
        bloomButton = MenuButton:new(toggleBloom, "Bloom: On", rightX,765, rightW,75),
        normalMappingButton = MenuButton:new(toggleNormalMapping, "Normal mapping: On", rightX,870, rightW,75),

        MenuButton:new(returnToPreviousMenu, t.back, "center",960),
    },

    updateMenu = updateMenu,
}

menu_settings = menu


return file
