-- File Handler Library: handles requiring, initializing, updating, and drawing all scripts
local handler = {scriptList = {}, sourcePaths = {}}

local flagAfterName = "renderAfter" -- The flag used to determine if a script should be rendered after others


--- Loads all Lua files in the listed directories and reports progress after each file.
--- @param list table # Directories to search recursively for Lua files.
--- @param ignoreList table # List of Lua files to ignore during requiring.
--- @param onProgress any # Optional callback receiving (current, total, sourcePath, finalTotal) after each file is required.
function handler:requireFiles(list, ignoreList, onProgress)
    local files = {} -- all Lua files collected from the directories

    local function collectFiles(currentDir)
        local items = lf.getDirectoryItems(currentDir)

        for i = 1, #items do
            local item = items[i]
            local itemPath = currentDir .. "/" .. item

            if item:sub(-4) == ".lua" then
                local ignore = false
                for j = 1, #ignoreList do
                    if item == ignoreList[j] then
                        ignore = true
                        break
                    end
                end

                if not ignore then
                    table.insert(files, itemPath:sub(1, -5))
                end
            else
                collectFiles(itemPath)
            end
            love.event.pump()
        end
    end

    for i = 1, #list do
        collectFiles(list[i])
    end

    for i = 1, #files do
        local scriptPath = files[i]
        if DEBUG then
            print_log("(" .. i .. "/" .. #files .. ")" .. "required: " .. scriptPath)
        end

        local script = require(scriptPath)
        if script and script ~= true and not script.ignore then
            table.insert(handler.scriptList, script)
            handler.sourcePaths[script] = scriptPath
        end

        love.event.pump()
    end

    local finalTotal = #files + #handler.scriptList

    if onProgress then
        local keepLoading = onProgress(0, #files, nil, finalTotal)
        if keepLoading == false then
            return false
        end

        for i = 1, #files do
            keepLoading = onProgress(i, #files, files[i], finalTotal)
            if keepLoading == false then
                return false
            end
            love.event.pump()
        end
    end

    return true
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


--- Initializes all scripts in the sorted script list and reports each completed step.
--- @param onProgress any # Optional callback receiving (current, total, sourcePath) after each script is initialized.
function handler:initScripts(onProgress)
    table.sort(handler.scriptList, sortScriptList)

    if onProgress then
        local keepLoading = onProgress(0, #handler.scriptList, nil)
        if keepLoading == false then
            return false
        end
    end

    for i = 1, #handler.scriptList do
        local script = handler.scriptList[i]

        if script.init then
            script:init()
        end

        if onProgress then
            local keepLoading = onProgress(i, #handler.scriptList, handler.sourcePaths[script])
            if keepLoading == false then
                return false
            end
        end
        love.event.pump()
    end

    return true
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
