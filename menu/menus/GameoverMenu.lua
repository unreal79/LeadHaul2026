-- Game over menu: offers restart at last save or full pistol-start.
local file = {priority = 15}


--- Loads the most recent level-start save and starts playing.
local function loadRecentSave()
    Game.state = "playing"
    Persistence:load("Level start")
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Resets player to pistol-start state and restarts from the current level.
local function pistolStart()
    Game.state = "playing"
    Persistence:load("Level start")
    Player:setToStartState()
    Persistence:save("Level start")
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end

local menu = {
    state = "gameover",

    elements = {
        MenuRect:new({0,0,0,.3}, 0,80,640,30),
        MenuButton:new(loadRecentSave, "Restart", "center",160),
        MenuButton:new(pistolStart, "Pistol start", "center",195),
        MenuButton:new(returnToMainMenu, "Return to main menu", "center",230),

        MenuText:new("You are dead", {215 / 255,45 / 255,45 / 255}, "center",80, "center", 0, 2,2),
    },
}

menu_gameover = menu


return file
