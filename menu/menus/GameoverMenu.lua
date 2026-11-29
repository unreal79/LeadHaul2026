-- Game over menu: offers restart at last save or full pistol-start.
local file = {priority = 15}


--- Loads the most recent level-start save and starts playing.
local function loadRecentSave()
    Game.state = "playing"
    Persistence:load("level_start")
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Resets player to pistol-start state and restarts from the current level.
local function pistolStart()
    Game.state = "playing"
    Persistence:load("level_start")
    Player:setToStartState()
    Persistence:save("level_start")
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end

local menu = {
    state = "gameover",

    elements = {
        MenuRect:new({0,0,0,.3}, 0,240,lg.getWidth(),130),
        MenuButton:new(loadRecentSave, t.restart, "center",480),
        MenuButton:new(pistolStart, t.pistol_start, "center",585),
        MenuButton:new(returnToMainMenu, t.return_to_main_menu, "center",690),

        MenuText:new(t.game_over, {215 / 255, 45 / 255, 45 / 255}, "center",240, "center", 0, 2,2),
    },
}

menu_gameover = menu


return file
