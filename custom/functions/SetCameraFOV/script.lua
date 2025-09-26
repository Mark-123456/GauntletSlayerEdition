-- =============================================================================
-- Author: Skapp
-- Description: Changes the camera follow distance
-- =============================================================================

local MOD_NAME = "SetCameraFOV"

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

-- Log that the mod has loaded
log_message("INFO", "Loaded")

local TARGET_SCRIPT_KEY = "lua.managers.camera_manager"


-- Configurable setting
local FOLLOW_DISTANCE = 36 -- Change this value to adjust camera distance


-- Track which camera states have already been logged
local printed_for_state = {}

-- -----------------------------------------------------------------------------
-- Callback when camera_manager.lua is loaded
-- -----------------------------------------------------------------------------
local function on_camera_manager_loaded()
    log_message("INFO", "CallbackTriggered: on_camera_manager_loaded() was called!")

    log_message("INFO", "Waiting for CameraManager.set_state to be available...")

    if Mods and Mods.hook then
        local hooked_final = false

        Mods.hook:set(MOD_NAME .. "_DeferredHook", "Game.update",
            function(orig_game_update, game_self, dt)
                if not hooked_final and type(_G.CameraManager) == "table" then
                    hooked_final = true
                    log_message("INFO", "Hooking: CameraManager.set_state")

                    -- Hook: CameraManager.set_state
                    Mods.hook:set(MOD_NAME, "CameraManager.set_state",
                        function(orig_set_state, cam_self, state, notify)
                            local result = orig_set_state(cam_self, state, notify)

                            if not printed_for_state[state] then
                                log_message("INFO", "CallbackTriggered: CameraManager.set_state for state: " .. tostring(state))
                                printed_for_state[state] = true
                            end

                            cam_self.follow_distance = FOLLOW_DISTANCE
                            return result
                        end)

                    -- Hook: CameraManager.update
                    Mods.hook:set(MOD_NAME, "CameraManager.update",
                        function(orig_update, cam_self, dt_cam, input_data)
                            local result = orig_update(cam_self, dt_cam, input_data)
                            cam_self:set_target_follow_distance(FOLLOW_DISTANCE, true)
                            return result
                        end)

                    log_message("INFO", "Hooked: CameraManager.set_state")
                end
                return orig_game_update(game_self, dt)
            end)
    else
        log_message("ERROR", "Mods or Mods.hook unavailable when trying to register hooks!")
    end
end

-- Register the callback when camera_manager.lua is loaded
log_message("INFO", "Checking Mods table availability...")
if Mods then
    log_message("INFO", "Mods table exists, type: " .. type(Mods))
    if type(Mods) == "table" then
        log_message("INFO", "Mods is a table")
        if Mods.registerFileLoadCallback then
            log_message("INFO", "Mods.registerFileLoadCallback exists, type: " .. type(Mods.registerFileLoadCallback))
            if type(Mods.registerFileLoadCallback) == "function" then
                Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, on_camera_manager_loaded)
                log_message("INFO", "Registered FileLoadCallback using new API")
            else
                log_message("ERROR", "Mods.registerFileLoadCallback is not a function!")
            end
        else
            log_message("ERROR", "Mods.registerFileLoadCallback does not exist!")
        end
    else
        log_message("ERROR", "Mods is not a table!")
    end
else
    log_message("ERROR", "Mods table does not exist!")
end