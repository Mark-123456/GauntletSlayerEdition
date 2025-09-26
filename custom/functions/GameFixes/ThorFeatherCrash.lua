-- =================================================================================================
-- Author: Skapp
-- Purpose: Fixes crash when using golden feather relic on units that lose their transform settings mid-ability (chickens affected by Thor pot).
-- =================================================================================================

local MOD_NAME = "GameFixes"

local mod_logger = nil
if Mods and type(Mods) == "table" and Mods.logger and type(Mods.logger) == "table" and Mods.logger.get_logger then
    local success, result = pcall(function()
        return Mods.logger.get_logger(MOD_NAME)
    end)
    if success and result then
        mod_logger = result
    end
end

local function log_message(level, message)
    if mod_logger then
        mod_logger:log(message, level)
    end
end

log_message("INFO", "Loaded")

-- Override require to patch golden_feather.lua
local original_require = require
require = function(path, ...)
    local result = original_require(path, ...)
    if path == "gameobjects/relics/golden_feather" then
        log_message("INFO", "Patching golden_feather.lua to add unit_path nil check and interfaces check")
        -- Patch on_exit_custom
        local original_on_exit = result.abilities.execute_transform.events[1].on_exit_custom
        result.abilities.execute_transform.events[1].on_exit_custom = function(event_handler, event)
            local success, err = pcall(function()
                local target_unit = event.target_unit

                if not DamageReceiverComponent.is_alive(target_unit) then
                    return
                end

                local unit = event.owner_unit

                if not EntityAux.owned(unit) then
                    return
                end

                local position = Unit.world_position(target_unit, 0)
                local rotation = Unit.world_rotation(target_unit, 0)
                local target_settings = LuaSettingsManager:get_settings_by_unit(target_unit)
                local unit_path = target_settings.golden_feather_unit

                if not unit_path then
                    log_message("WARNING", "unit_path is nil, preventing crash")
                    return
                end

                local spawn_success, entity = pcall(event_handler.entity_spawner.spawn_entity, event_handler.entity_spawner, unit_path, position, rotation)
                if not spawn_success then
                    log_message("ERROR", "Failed to spawn entity " .. unit_path .. ": " .. tostring(entity))
                    return
                end

                NetworkUnitSynchronizer:add(entity)

                local component = event_handler.ability_component

                if EntityAux.owned(target_unit) then
                    component.entity_spawner:despawn_entity(target_unit)
                else
                    Unit.set_unit_visibility(target_unit, false)
                    component:trigger_rpc_event_to(EntityAux.owner(target_unit), "rpc_destroy_entity_request", target_unit)
                end
            end)
            if not success then
                log_message("ERROR", "Feather relic on_exit_custom crashed: " .. tostring(err))
            end
        end

        -- Patch predicate to check interfaces
        result.abilities.selet_target_event.target_predicates = {
            function(component, unit, context, target_unit)
                local settings = LuaSettingsManager:get_settings_by_unit(target_unit)
                if not settings or not settings.golden_feather_unit then
                    return false
                end
                if not target_unit or not target_unit.interfaces then
                    return false
                end
                return true
            end
        }

        log_message("INFO", "Patched on_exit_custom and predicate successfully")
    end
    return result
end