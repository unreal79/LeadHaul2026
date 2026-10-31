-- File Handler Library: handles requiring, initializing, updating, and drawing all scripts
local handler = {scriptList = {}}

local flagAfterName = "renderAfter" -- The flag used to determine if a script should be rendered after others


-- Requires all Lua files in a directory and its subdirectories, excluding the file handler itself.
function handler:requireFiles(dir)
    local items = lf.getDirectoryItems(dir)

    for i = 1, #items do
        local item = items[i]

        if item:sub(item:len()-3) == ".lua" then
            if item ~= "fileHandler.lua" then
                print_log("required: " .. item .. " in " .. dir)
                local script = require(dir .. "/" .. item:sub(1, item:len() - 4))
                if script and script ~= true and not script.ignore then
                    table.insert(handler.scriptList, script)
                end
            end
        else
            handler:requireFiles(dir .. "/" .. item)
        end
    end
end


--- Sorts the script list based on priority before initialization
local function sortScriptList(o1, o2)
    local p1 = o1 and o1.priority
    local p2 = o2 and o2.priority

    if p1 == nil and p2 == nil then
        return false
    end
    if p1 == nil then
        return false
    end
    if p2 == nil then
        return true
    end

    return p1 < p2
end


--- Initializes all scripts in the sorted script list
function handler:initScripts()
    table.sort(handler.scriptList, sortScriptList)
    for i = 1, #handler.scriptList do
        local script = handler.scriptList[i]

        if script.init then
            script:init()
        end
    end
end


--- Updates all scripts in the script list
function handler:updateScripts()
    for i = 1, #handler.scriptList do
        local script = handler.scriptList[i]

        if script.update then
            script:update()
        end
    end
end


--- Draws all scripts that are not marked to render after
function handler:drawScripts()
    for i = 1, #handler.scriptList do
        local script = handler.scriptList[i]

        if script.draw and not script[flagAfterName] then
            script:draw()
        end
    end
end


--- Draws all scripts that are marked to render after
function handler:drawScriptsAfter()
    for i = 1, #handler.scriptList do
        local script = handler.scriptList[i]

        if script and script.draw and script[flagAfterName] == true then
            script:draw()
        end
    end
end


return handler
