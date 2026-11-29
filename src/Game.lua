-- Global game state manager (current screen, state transitions).
local file = {priority = -1}

Game = {}


--- Creates the Game singleton; sets initial state to "mainmenu".
function Game:new()
    local inst = Class:init(Game)

    lg.setMeshCullMode("back")
    inst.state = "mainmenu" -- playing, gameover, mainmenu, paused, endscreen, settings, levelselect

    return inst
end


--- Per-frame game state update hook (currently empty).
function Game.update(self)
    KnifeTimer.update(love.timer.getDelta(), self.GameTimers)
end


--- Initializes the Game singleton.
function file:init()
    Game = Game:new()
    Game.GameTimers = {}
end


--- Calls Game:update every frame.
function file:update()
    Game:update()
end


return file
