-- Main menu: entry point with continue, level select, settings, and quit.
local file = {priority = 15}


--- Loads the most recent level-start save and starts playing.
local function loadRecentSave()
    Game.state = "playing"
    Persistence:load("level_start")
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Opens the level select screen.
local function levelSelect()
    Game.state = "levelselect"
end


--- Exits the application.
local function quit()
    love.event.quit()
end


--- Opens the settings screen and remembers the main menu as the return state.
local function goToSettings()
    settingsReturnState = "mainmenu"
    Game.state = "settings"
end


--- Per-frame menu logic (camera movement, dynamic label updates).
local function updateMenu(self)
    local mx,my = Controller:getCursorPos()
    local factor = .15

    mx = (mx / Hud.defaultW - .5) * factor
    my = (-my / Hud.defaultH + .25) * factor

    g3d.camera.lookInDirection(22.3,-.5,20.7, rad(160) + mx,my)
end


--- One-time menu initialisation called when this menu first becomes active.
local function initMenu(self)
    if World.levelName ~= "menu" then World:loadLevel("menu") end
    g3d.camera.lookInDirection(22.3,-.5,20.7, rad(160),0)
end

local menu = {
    state = "mainmenu",

    elements = {
        MenuImage:new(lg.newImage("assets/hud/logo.png"), 10,10),

        MenuButton:new(loadRecentSave, t.continue, 15,150),
        MenuButton:new(levelSelect, t.level_select, 15,185),
        MenuButton:new(goToSettings, t.settings, 15,220),
        MenuButton:new(quit, t.exit, 15,255),
    },

    updateMenu = updateMenu,
    initMenu = initMenu,
}

menu_main = menu


return file
