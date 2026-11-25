-- Level select menu: lets the player start any episode level from scratch.
local file = {priority = 16}


--- Loads the most recent level-start save and starts playing.
local function loadRecentSave()
    Game.state = "playing"
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Loads and starts Episode 1, Mission 1.
local function e1m1()
    Game.state = "playing"
    World:loadLevel("e1m1")
    Player:setToStartState()
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Loads and starts Episode 1, Mission 2.
local function e1m2()
    Game.state = "playing"
    World:loadLevel("e1m2")
    Player:setToStartState()
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Loads and starts Episode 1, Mission 3.
local function e1m3()
    Game.state = "playing"
    World:loadLevel("e1m3")
    Player:setToStartState()
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Loads and starts Episode 1, Mission 4.
local function e1m4()
    Game.state = "playing"
    World:loadLevel("e1m4")
    Player:setToStartState()
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Loads and starts Episode 1, Mission 5.
local function e1m5()
    Game.state = "playing"
    World:loadLevel("e1m5")
    Player:setToStartState()
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Loads and starts Episode 1, Mission 6 (final).
local function e1m6()
    Game.state = "playing"
    World:loadLevel("e1m6")
    Player:setToStartState()
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
end


local function updateMenu(self)
    self.elements.level1Button.label = get_localized(t.level_number, 1)
    self.elements.level2Button.label = get_localized(t.level_number, 2)
    self.elements.level3Button.label = get_localized(t.level_number, 3)
    self.elements.level4Button.label = get_localized(t.level_number, 4)
    self.elements.level5Button.label = get_localized(t.level_number, 5)
end


local x = 45
local y = 300
local w,h = 225,90
local spacing = 15
local menu = {
    state = "levelselect",

    elements = {
        backButton = MenuButton:new(returnToMainMenu, t.back, x, 1080 - 75 - x),

        level1Button = MenuButton:new(e1m1, get_localized(t.level_number, 1), x, y, w,h),
        level2Button = MenuButton:new(e1m2, get_localized(t.level_number, 2), x + (w + spacing), y, w,h),
        level3Button = MenuButton:new(e1m3, get_localized(t.level_number, 3), x + (w + spacing) * 2, y, w,h),
        level4Button = MenuButton:new(e1m4, get_localized(t.level_number, 4), x + (w + spacing) * 0, y + h + spacing, w,h),
        level5Button = MenuButton:new(e1m5, get_localized(t.level_number, 5), x + (w + spacing) * 1, y + h + spacing, w,h),
        finalButton = MenuButton:new(e1m6, t.final_level, x + (w + spacing) * 2, y + h + spacing, w,h),

        title = MenuText:new(t.level_select, {219 / 255,244 / 255,252 / 255}, x + spacing,120, "left", 0, 2,2),
    },

    updateMenu = updateMenu,
}

menu_levelselect = menu


return file
