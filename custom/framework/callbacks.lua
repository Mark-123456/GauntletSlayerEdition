-- #####################################################################################################################
-- ##### callbacks.lua  ###############################################################################################
-- #####################################################################################################################

-- Callback utilities to handle multiple FileLoadCallbacks for the same script key without overwriting
--
-- USAGE:
-- Instead of Mods.FileLoadCallbacks[key] = callback (which overwrites),
-- use Mods.registerFileLoadCallback(key, callback) to chain them automatically.
--
local Callbacks = {}

--
-- Register a FileLoadCallback that chains with existing ones instead of overwriting
-- Usage: Mods.registerFileLoadCallback("lua.managers.some_manager", function() ... end)
--
function Mods.registerFileLoadCallback(script_key, callback)
    local existing = Mods.FileLoadCallbacks[script_key]
    if type(existing) == "function" then
        -- Chain: call existing first, then new
        Mods.FileLoadCallbacks[script_key] = function()
            existing()
            callback()
        end
    elseif type(existing) == "table" then
        -- If already a table of callbacks, add to it
        table.insert(existing, callback)
    else
        -- First callback
        Mods.FileLoadCallbacks[script_key] = callback
    end
end

-- Make Callbacks globally available (optional, since Mods.registerFileLoadCallback is set on Mods)
_G.Callbacks = Callbacks

Logger.framework(Logger.Module.Callbacks .. ": " .. Logger.Msg.Loaded)

return Callbacks