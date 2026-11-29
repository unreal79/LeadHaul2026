-- Configures the player spawn and look target for e1m4.


local function onStartE1M4()
    WorldSpawner:setPlayerSpawnOverride(44, 7)
    WorldSpawner:setPlayerLookTargetOverride(44, 10)
end


return onStartE1M4
