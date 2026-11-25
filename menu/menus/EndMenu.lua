-- End screen menu: shows kill/secret stats and advances to the next level.
local file = {priority = 15}


--- Advances to the next level, or returns to main menu on the final level.
local function continue()
    if World.levelName == "e1m6" then
        Game.state = "mainmenu"
    else
        Game.state = "playing"
        World:loadLevel(World.nextlevel)
        Persistence:save("level_start")
    end
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
    lm.setPosition(lg.getWidth() / 2, lg.getHeight() / 2)
end


--- Per-frame menu update callback.
local function update(self)
    self.elements.killCount.label = get_localized(t.kills, Enemy.killed, Enemy.totalCount)
    self.elements.secretCount.label = get_localized(t.secrets, SecretArea.secretsFound, SecretArea.totalSecrets)

    if Enemy.killed == Enemy.totalCount then
        self.elements.killCount.color = {1,230 / 25, 90 / 255}
    else
        self.elements.killCount.color = {1,1,1}
    end
    if SecretArea.secretsFound == SecretArea.totalSecrets then
        self.elements.secretCount.color = {1,230 / 25, 90 / 255}
    else
        self.elements.secretCount.color = {1,1,1}
    end

    Player:parentCamera()

    if World.levelName == "e1m6" then
        self.elements.continueButton.label = t.return_to_main_menu
    else
        self.elements.continueButton.label = t.continue
    end
end

local x = 45
local menu = {
    state = "endscreen",

    elements = {
        continueButton = MenuButton:new(continue, t.continue, x, 1080 - 75 - x),

        MenuText:new(t.completed, {219 / 255,244 / 255,252 / 255}, x,120, "left", 0, 2,2),
        killCount = MenuText:new(get_localized(t.kills, 0,0), {219 / 255,244 / 255,252 / 255}, x,300, "left", 0, 1,1),
        secretCount = MenuText:new(get_localized(t.secrets, 0,0), {219 / 255,244 / 255,252 / 255}, x,360, "left", 0, 1,1),
    },

    updateMenu = update,
}

menu_endscreen = menu


return file
