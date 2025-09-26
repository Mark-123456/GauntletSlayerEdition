-- #####################################################################################################################
-- ##### eventbus.lua  #################################################################################################
-- #####################################################################################################################

-- Simple global event bus for mods and framework
local EventBus = {}
local listeners = {}

-- Register a listener for an event
function EventBus.on(event, callback)
    if type(event) ~= "string" or type(callback) ~= "function" then return end
    listeners[event] = listeners[event] or {}
    table.insert(listeners[event], callback)
end

-- Remove a listener for an event (optional, not required for basic use)
function EventBus.off(event, callback)
    if not listeners[event] then return end
    for i, cb in ipairs(listeners[event]) do
        if cb == callback then
            table.remove(listeners[event], i)
            break
        end
    end
end

-- Emit (trigger) an event
function EventBus.emit(event, data)
    if not listeners[event] then return end
    for _, cb in ipairs(listeners[event]) do
        local ok, err = pcall(cb, data)
        if not ok then
            print("[EventBus] ERROR in listener for '" .. event .. "': " .. tostring(err))
        end
    end
end

return EventBus
