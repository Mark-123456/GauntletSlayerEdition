-- =================================================================================================
-- Author: SavageDuck26, (Used Skapp's code as a reference.)
-- Version: 1.1
-- Purpose: Removes dark floors from the game. Like the light of Alfheim.
-- =================================================================================================

local MOD_NAME = "NoDarkFloors"
local TARGET_SCRIPT_KEY = "lua.managers.endless_client"

print("[" .. MOD_NAME .. "] Entering Alfheim...")

local function on_client_file_loaded()
    local deferred_hook  = MOD_NAME .. "_Deferred_GameUpdate"
    local finalised      = false

    Mods.hook:set(deferred_hook, "Game.update", function(orig_update, game, dt)
        if not finalised and type(_G.EndlessClient) == "table" then
            finalised = true
            Mods.hook:set(MOD_NAME, "EndlessClient.apply_floor_rules",
                function(original, self, layout_info)
                    local rules = EndlessServer.get_floor_rules(self._floor_index)
                    layout_info.is_dark = false
                    if rules.dark then
                        layout_info.is_dark = false
                    end
                end)
            Mods.hook:remove("Game.update", deferred_hook)
        end
        return orig_update(game, dt)
    end)
end

Mods.FileLoadCallbacks[TARGET_SCRIPT_KEY] = on_client_file_loaded