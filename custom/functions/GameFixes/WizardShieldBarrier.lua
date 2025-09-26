-- =================================================================================================
-- Author: Skapp
-- Purpose: Fix wizard barrier and shield by forcing resistance checks on remote hits (host + all clients)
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

local TARGET_SCRIPT_KEY = "lua.components.resistance_component"

local function on_target_loaded()
    log_message("INFO", "Patching ResistanceComponent")
    local function should_force_resistance(self_rc, unit, context)
        -- Wizard ultimate shield sets this
        if Unit and Unit.get_data and Unit.get_data(unit, "protective_bubble") then
            return true
        end
        -- Anything flagged globally immune
        local settings = context and context.settings
        local r = settings and settings.resistances
        return r and r.all == "immune"
    end

    local function wrap_call_hit()
        -- Hook wrappers receive the original function as the first argument from the hook system.
        return function(original_func, self_rc, unit, context, hit)
            if hit and hit.is_remote_hit and not hit.ignore_resistances then
                if should_force_resistance(self_rc, unit, context) then
                    log_message("INFO", "Forced check_hit for remote hit on protected unit")
                    self_rc:check_hit(unit, hit)
                end
            end

            return original_func(self_rc, unit, context, hit)
        end
    end

    if Mods and Mods.hook then
        local finalized = false
        local deferred_hook_name = MOD_NAME .. "_DeferredHook"

        Mods.hook:set(deferred_hook_name, "Game.update", function(original_game_update_func, self, dt)
            if not finalized then
                if type(ResistanceComponent) == "table" then
                --if type(ResistanceComponent) == "table" and type(ResistanceComponent.call_master_hit) == "function" and type(ResistanceComponent.call_prediction_hit) == "function" then
                    finalized = true
                    log_message("INFO", "TargetsAvailable Installing hooks now")

                    Mods.hook:set(MOD_NAME, "ResistanceComponent.call_master_hit", wrap_call_hit())
                    Mods.hook:set(MOD_NAME, "ResistanceComponent.call_prediction_hit", wrap_call_hit())

                    log_message("INFO", "HooksInstalled")

                    Mods.hook:remove("Game.update", deferred_hook_name)
                end
            end

            return original_game_update_func(self, dt)
        end)
    else
        log_message("ERROR", "Mods.hook system not available; cannot install runtime hooks")
    end
end

Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, on_target_loaded)