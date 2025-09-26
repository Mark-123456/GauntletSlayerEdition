-- =================================================================================================
-- Author: SavageDuck26 (modified)
-- Purpose: Modifies Cultist Zealot to spawn a Demon Melee on death
-- =================================================================================================

local MOD_NAME = "SummonerCultistZealot"

local is_host_summoners = false

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)

    if path == "gui/screen_main_menu_ui" and result then
        is_host_summoners = false
    end

    if path == "gui/popup_hosting_lobby_ui" and result then
        is_host_summoners = true
    end

    if path == "characters/cultist_zealot/cultist_zealot" and result and is_host_summoners == true then
        -- Modify the on_death ability to include spawning a demon melee
        if result.abilities.on_death then
            if result.abilities.on_death.on_exit then
                local original_on_exit = result.abilities.on_death.on_exit.custom_callback
                result.abilities.on_death.on_exit.custom_callback = function(component, unit, ability)
                    -- Call original on_exit if it exists
                    if original_on_exit then
                        original_on_exit(component, unit, ability)
                    end
                    
                    -- Spawn demon melee at the zealot's position
                    local position = Unit.world_position(unit, 0)
                    local rotation = Unit.world_rotation(unit, 0)
                    component.entity_spawner:spawn_entity(
                        "characters/demon_melee/demon_melee",
                        position,
                        rotation,
                        nil,
                        { spawn_info_key = "default" }
                    )
                end
            end
        end
    end
    return result
end)