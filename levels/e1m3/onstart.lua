-- Configures the player spawn and look target for e1m3.


local function onStartE1M3()
    WorldSpawner:setPlayerSpawnOverride(23, 5)
    WorldSpawner:setPlayerLookTargetOverride(23, 7)
end


return onStartE1M3
