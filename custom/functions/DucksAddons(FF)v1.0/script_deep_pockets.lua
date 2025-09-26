-- =================================================================================================
-- Author: SavageDuck26
-- Version: 1.0
-- Purpose: Max keys to 9
-- =================================================================================================

local MOD_NAME = "DeepPockets"

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)

    if path == "lua/components/inventory_component" then 
        InventoryComponent.MAX_KEYS = 9
    end

    return result
end)