-- Save and load player progress by serialising game state to a Lua script file.
local file = {priority = .1}

Persistence = {}


--- Creates the Persistence singleton and ensures the save directory exists.
function Persistence:new()
    local inst = Class:init(Persistence)

    inst.location = "savegames"
    lf.createDirectory(inst.location)

    return inst
end


--- Serialises player state (level, weapons, ammo, health) to a Lua script file.
function Persistence.save(self, name, location)
    name = name or os.date("%c", os.time())
    location = location or self.location
    lf.createDirectory(location)

    local path = location .. "/" .. name -- Full path to the save file.

    local saveString = "return function ()\n\n print('loading...')\n\n"

    -- save level
    saveString = saveString.."World:loadLevel('"..World.levelName.."')\n\n"

    -- save weapons
    saveString = saveString.."Player.weapons = {"
    for i, w in pairs(Player.weapons) do
        saveString = saveString.."'"..w.."',"
    end
    saveString = saveString.."}\n\n"

    -- save ammo
    for i, a in pairs(Player.ammo) do
        saveString = saveString.."Player.ammo["..i.."].count = "..a.count.."\n"
    end
    saveString = saveString.."\n"

    -- save golden melee
    saveString = saveString.."Player:setGoldenMelee("..tostring(Player.meleeGolden)..")\n\n"

    -- set health and armor
    saveString = saveString.."Player.health = "..Player.health.."\n"
    saveString = saveString.."Player.armor = "..Player.armor.."\n\n"

    -- set holding weapon
    saveString = saveString.."Player:switchWeapon(1)\n\n"

    -- finish
    saveString = saveString.."end"
    -- print_log("Save string: "..saveString)
    lf.write(path, saveString)
end


--- Loads and executes a save file; starts a new game if the file is missing.
function Persistence.load(self, name, location)
    location = location or self.location
    local path = location.."/"..name

    local loadString = lf.read(path)

    if loadString then
        local dummy_func = function() end
        local ok, loadFunc = pcall(load(loadString) or dummy_func)
        if ok and loadFunc and loadFunc ~= dummy_func then
            loadFunc()
        else
            print_log("Error loading file : `" .. name .. "` at " .. location)
        end
    else
        print_log("File `" .. name .. "` at " .. location .. " does not exist")
        Player:setToStartState()
        World:loadLevel("e1m1")
        Persistence:save(name, location)
    end
end


--- Initializes the Persistence singleton.
function file:init()
    Persistence = Persistence:new()
end


return file
