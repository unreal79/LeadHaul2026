-- Settings menu: fullscreen, audio volume, aim sensitivity.
local file = {priority = 15}


--- Toggles fullscreen mode on or off.
local function toggleFullscreen()
    lw.setFullscreen(not lw.getFullscreen())
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
    Settings:setFullscreen(lw.getFullscreen())
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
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


--- Switches between the available interface languages.
local function switchLanguage()
    language = language % #t.language_name + 1
    Settings:setLanguage(language)
end


--- Updates dynamic labels and keeps the main-menu camera movement.
local function updateMenu(self)
    Settings:syncMenu()
    self.elements.languageButton.label = get_localized(t.language) .. ": " .. get_localized(t.language_name)
    menu_main.updateMenu(self)
end


local x = 15
local menu = {
    state = "settings",

    elements = {
        MenuText:new(t.settings, {219/255, 244/255, 252/255}, x,40, "left", 0, 1.3,1.3),

        languageButton = MenuButton:new(switchLanguage, get_localized(t.language), x,80),
        MenuButton:new(toggleFullscreen, t.full_screen, x,150),
        masterVolumeSlider = MenuSlider:new(setAudioVolume, t.master_volume, x,185, nil,nil, .05, .5),
        musicVolumeSlider = MenuSlider:new(setMusicVolume, t.music_volume, x,220, nil,nil, .05, .5),
        aimSensitivitySlider = MenuSlider:new(setAimSensitivity, t.aim_sensitivity, x,255, nil,nil, .025, .25, .05, .5),
        MenuButton:new(returnToMainMenu, t.back, x,360 - 25 - x),
    },

    updateMenu = updateMenu,
}

menu_settings = menu


return file
