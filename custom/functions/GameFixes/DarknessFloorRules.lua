-- =================================================================================================
-- Author: Skapp
-- Purpose: Keeps the game from making every floor dark unless its rule says so
-- ================================================================================================

local MOD_NAME = "GameFixes"

-- Initialize logger for this mod
local mod_logger = nil
if Mods and type(Mods) == "table" and Mods.logger and type(Mods.logger) == "table" and Mods.logger.get_logger then
    local success, result = pcall(function()
        return Mods.logger.get_logger(MOD_NAME)
    end)
    if success and result then
        mod_logger = result
    end
end

-- Helper function to log messages (uses the framework logger if available)
local function log_message(level, message)
    if mod_logger then
        mod_logger:log(message, level)
    end
end

log_message("INFO", "Loaded")

local TARGET_SCRIPT_KEY = "lua.managers.endless_server"

-- ------------------------------------------------------------------------------------------------
-- -- Callback when the game *loads* endless_server.lua or endless_client.lua
-- ------------------------------------------------------------------------------------------------
local function on_server_file_loaded()

    Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, function()
        local deferred_hook  = MOD_NAME .. "_Deferred_GameUpdate"
        local finalised      = false
        local logged_floors  = {}  -- Track logged floors to prevent spam
        local last_log_time  = 0   -- Rate limit logging

        Mods.hook:set(deferred_hook, "Game.update", function(orig_update, game, dt)
            if not finalised and type(_G.EndlessServer) == "table" then
                finalised = true
                log_message("INFO", "Hooking EndlessServer.get_floor")

                -- =============================================================================
                -- Hook: EndlessServer.get_floor
                -- =============================================================================
                Mods.hook:set(MOD_NAME, "EndlessServer.get_floor",
                    function(original, floor_index)
                        local floor = original(floor_index)
                        -- Fix: Set floor.dark based on rules.dark, not always true
                        if floor and floor.rules then
                            floor.dark = floor.rules.dark or false
                        end
                        -- Log only once per floor and rate-limited to prevent spam
                        local current_time = os.clock()
                        if not logged_floors[floor_index] and current_time - last_log_time > 1 then
                            log_message("INFO", "Fixed darkness for floor %d: %s", floor_index, tostring(floor.dark))
                            logged_floors[floor_index] = true
                            last_log_time = current_time
                        end
                        return floor
                    end)

                -- Remove the one off deferred hook
                Mods.hook:remove("Game.update", deferred_hook)
                log_message("INFO", "Hooked EndlessServer.get_floor")
            end

            return orig_update(game, dt)
        end)
    end)
end

if Mods and Mods.hook then
    on_server_file_loaded()
else
    return on_server_file_loaded
end