-- Settings menu: fullscreen, resolution scale, audio volume, aim sensitivity.
local file = {priority = 15}


--- Toggles fullscreen mode on or off.
local function toggleFullscreen()
    lw.setFullscreen(not lw.getFullscreen())
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
end


--- Updates the render canvas resolution scale.
local function setResolutionScale(scale)
    Screen:setResolutionScale(scale * .75 + .25)
end


--- Sets the global Love2D audio volume.
local function setAudioVolume(volume)
    la.setVolume(volume)
end


--- Adjusts the mouse aim sensitivity multiplier.
local function setAimSensitivity(sensitivity)
    Controller:setAimSensitivity(sensitivity / 2 + .05)
end


--- Switches between the available interface languages.
local function switchLanguage()
    language = language % #t.language_name + 1
end


--- Updates dynamic labels and keeps the main-menu camera movement.
local function updateMenu(self)
    self.elements.languageButton.label = get_localized(t.language) .. ": " .. get_localized(t.language_name)
    menu_main.updateMenu(self)
end


local x = 15
local menu = {
    state = "settings",

    elements = {
        MenuButton:new(toggleFullscreen, t.full_screen, x,150),
        MenuSlider:new(setResolutionScale, t.resolution_scale, x,185, nil,nil, .1, 1),
        MenuSlider:new(setAudioVolume, t.master_volume, x,220, nil,nil, .1, 1),
        MenuSlider:new(setAimSensitivity, t.aim_sensitivity, x,255, nil,nil, .05, .5),
        languageButton = MenuButton:new(switchLanguage, get_localized(t.language), x,290),
        MenuButton:new(returnToMainMenu, t.back, x,360 - 25 - x),

        MenuText:new(t.settings, {219/255, 244/255, 252/255}, x,40, "left", 0, 2,2),
    },

    updateMenu = updateMenu,
}

menu_settings = menu


return file
