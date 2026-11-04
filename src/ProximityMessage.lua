-- One-shot trigger that shows a message when the player enters its radius.
local file = {priority = 0}

ProximityMessage = {list = {}}

local helpClickSound = la.newSource("assets/audio/helpclick.wav", "static")


--- Creates a proximity trigger at the given position with an optional radius.
function ProximityMessage:new(msg, x,z, radius)
    local inst = Class:init(ProximityMessage, Entity, {x,0,z})

    inst.radius = radius or 2
    inst.messageString = msg
    inst.sound = Sound:new(helpClickSound)
    inst.sound:setRelative(true)

    table.insert(ProximityMessage.list, inst)

    return inst
end


--- Displays the message and destroys this trigger when the player is close enough.
function ProximityMessage.show(self)
    if self:dist(Player) < self.radius then
        Message:new(self.messageString, 7)
        self.sound:play()
        self:destroy()
    end
end


--- Runs per-frame proximity check.
function ProximityMessage.update(self)
    self:show()
end


--- Removes the trigger from the world and entity list.
function ProximityMessage.destroy(self)
    Entity.destroy(self)

    removeFromTable(ProximityMessage.list, self)
end


return file
