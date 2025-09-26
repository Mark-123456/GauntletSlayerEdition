-- =================================================================================================
-- Author: Skapp
-- Purpose: Fixes audio bug when switching from Preslayer to Slayer Edition.
-- Preslayer had 0 dB defaults while Slayers had 4 dB defaults.
-- This ensures missing audio buses (especially master_slider_code) are set to 4 dB at startup and other missing presets default for a complete config.
-- =================================================================================================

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

local TARGET_SCRIPT_KEY = "lua.states.state_splash"

local function on_state_splash_loaded()
    if Mods and Mods.hook then
        local has_finalized_hooks = false
        local deferred_hook_name = MOD_NAME .. "_DeferredHook"

        Mods.hook:set(deferred_hook_name, "Game.update", function(original_game_update_func, self, dt)
            if not has_finalized_hooks and type(StateSplash) == "table" then
                has_finalized_hooks = true

                -- Hook StateSplash.on_enter to modify audio setup
                Mods.hook:set(MOD_NAME, "StateSplash.on_enter", function(original_on_enter_func, self_splash, params)
                    -- Call original on_enter
                    local result = original_on_enter_func(self_splash, params)

                    -- Fix missing audio volumes
                    local DEFAULT_DB = 4
                    local BUS_NAMES = {
                        "master_slider_code",
                        "music_slider_code", 
                        "sfx_slider_code",
                        "vo_slider_code"
                    }

                    for _, bus_name in ipairs(BUS_NAMES) do
                        local db = Application.user_setting("slayer", "sound", bus_name)
                        if not db then
                            Timpani.set_bus_volume(bus_name, DEFAULT_DB)
                            Application.set_user_setting("slayer", "sound", bus_name, DEFAULT_DB)
                        else
                        end
                    end

                    -- Preset other useful defaults
                    local gamma = Application.user_setting("slayer", "gamma")
                    if not gamma then
                        Application.set_user_setting("slayer", "gamma", "2.2")
                    end

                    local hud_alpha = Application.user_setting("slayer", "hud_alpha")
                    if not hud_alpha then
                        Application.set_user_setting("slayer", "hud_alpha", 1)
                    end

                    Application.save_user_settings()

                    return result
                end)

                Mods.hook:remove("Game.update", deferred_hook_name)
            end

            return original_game_update_func(self, dt)
        end)
    else
        log_message("ERROR", "Mods.hook system not available.")
    end
end

Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, on_state_splash_loaded)