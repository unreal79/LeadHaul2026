-- Configures the player spawn and look target for e1m2.


local function onStartE1M2()
    WorldSpawner:setPlayerSpawnOverride(24, 8)
    WorldSpawner:setPlayerLookTargetOverride(24, 10)
end


return onStartE1M2
