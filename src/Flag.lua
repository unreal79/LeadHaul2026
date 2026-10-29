-- Simple boolean event flags used to track level-wide state (e.g. switches activated).
local file = {priority = .1}

Flag = {list = {}}


--- Creates a new flag with the given ID and adds it to the global list.
function Flag:new(id)
    local inst = Class:init(Flag)

    inst.id = id

    table.insert(Flag.list, inst)

    return inst
end


--- Returns the flag with the given ID if it exists, otherwise false.
function Flag.isSet(self, id)
    for i, f in pairs(Flag.list) do
        if f.id == id then
            return f
        end
    end

    return false
end


--- Removes the flag from the global list.
function Flag.destroy(self)
    removeFromTable(Flag.list, self)
end


return file
