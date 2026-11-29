-- Configures the player spawn and look target for e1m5.


local function onStartE1M5()
    WorldSpawner:setPlayerSpawnOverride(38, 28)
    WorldSpawner:setPlayerLookTargetOverride(38, 27)
end


return onStartE1M5
