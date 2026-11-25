-- Pause menu: offers resume or exit to main menu.
local file = {priority = 15}


--- Resumes the game from the paused state.
local function resume()
    Game.state = "playing"
    Player:parentCamera()
    g3d.resetInterpolation()
end


--- Opens the settings screen and remembers the pause menu as the return state.
local function openSettings()
    settingsReturnState = "paused"
    Game.state = "settings"
end


--- Transitions the game state back to the main menu.
local function returnToMainMenu()
    Game.state = "mainmenu"
end


--- Returns to gameplay when Escape is pressed in the pause menu.
local function updateMenu(self)
    Player:parentCamera()

    if pauseMenuOpenedThisFrame then
        pauseMenuOpenedThisFrame = false
        return
    end

    if Controller:toggledPause() then
        resume()
    end
end


local menu = {
    state = "paused",

    elements = {
        MenuButton:new(resume, t.continue, "center",480),
        MenuButton:new(openSettings, t.settings, "center",585),
        MenuButton:new(returnToMainMenu, t.exit_level, "center",690),
        MenuText:new(t.paused, {219 / 255,244 / 255,252 / 255}, "center",240, "center", 0, 2,2),
    },

    updateMenu = updateMenu,
}

menu_pause = menu


return file
