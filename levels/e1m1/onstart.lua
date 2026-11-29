-- Configures the player spawn and look target, then creates tutorial messages.


local function onStartE1M1()
    WorldSpawner:setPlayerSpawnOverride(1, 11)
    WorldSpawner:setPlayerLookTargetOverride(2, 7)

    ProximityMessage:new(get_localized(t.prompt_interact, Controller.binds.interact[1]), 3.5,7.5, 2)
    ProximityMessage:new(get_localized(t.prompt_fire, Controller.binds.fire[1]), 5.5,13.5, 2)
    ProximityMessage:new(get_localized(t.prompt_melee, Controller.binds.melee[1]), 15.5,19.5, 2)
end


return onStartE1M1
