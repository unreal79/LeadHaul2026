-- Configures the player spawn and look target for e1m6.


local function onStartE1M6()
    WorldSpawner:setPlayerSpawnOverride(3, 28)
    WorldSpawner:setPlayerLookTargetOverride(10, 28)
end


return onStartE1M6
