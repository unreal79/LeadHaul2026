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


local x = 15
local menu = {
    state = "settings",

    elements = {
        MenuButton:new(toggleFullscreen, "Fullscreen", x,150),
        MenuSlider:new(setResolutionScale, "Resolution scale", x,185, nil,nil, .1, 1),
        MenuSlider:new(setAudioVolume, "Audio volume", x,220, nil,nil, .1, 1),
        MenuSlider:new(setAimSensitivity, "Aim sensitivity", x,255, nil,nil, .05, .5),
        MenuButton:new(returnToMainMenu, "Back", x,360 - 25 - x),

        MenuText:new("Settings", {219/255, 244/255, 252/255}, x,40, "left", 0, 2,2),
    },

    updateMenu = menu_main.updateMenu,
}

menu_settings = menu


return file
