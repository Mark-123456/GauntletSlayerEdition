-- #####################################################################################################################
-- ##### class.lua  ####################################################################################################
-- #####################################################################################################################

-- A wrapper for the game's 'class' function to ensure new classes are globally accessible.
-- Store the original 'class' function if it exists, before we overwrite it.
-- This check ensures we only store it once.
if not Mods.original_class then
    Mods.original_class = class
end

local rawset = rawset

-- This table will store references to all classes created via the wrapped 'class' function.
-- It makes it easier for other mods to inspect or extend game classes.
_G.CLASS = _G.CLASS or {}

-- Overwrite the global 'class' function with our wrapper.
class = function(class_name, super_name, ...)
    -- Call the original function to get the class object.
    local result = Mods.original_class(class_name, super_name, ...)

    -- Ensure the class is available in the global scope (_G) and our CLASS table.
    rawset(_G, class_name, result)
    rawset(_G.CLASS, class_name, result)

    return result
end

Logger.framework(Logger.Module.Class .. ": " .. Logger.Msg.Loaded)

