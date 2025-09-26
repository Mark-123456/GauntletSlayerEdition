-- =================================================================================================
-- Author: SavageDuck26
-- Version: 3.2
-- Purpose: Chaos :) (Unrestricted spawning of enemies; spawn rates jacked up.)
-- =================================================================================================

local MOD_NAME = "ChaosMode"
print("[" .. MOD_NAME .. "] Spinning some chaos into the web...")

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)
    
    if path == "lua/settings/encounter_settings" and result then

        if Application and Application.set_user_setting then
            Application.set_user_setting("slayer", "difficulty", "hard")
            Application.save_user_settings()
            _G.DIFFICULTY_DEFAULT = "hard"
        end
        
        if result and result[2] then
            for i = 1, #result[2] do
                result[2][i] = 500000
            end
        end
        
        if result and result[3] then
            for i = 1, #result[3] do
                result[3][i] = 500000
            end
        end

        if result and result[4] then
            for env_name, env in pairs(result[4]) do
                for _, group_list in pairs(env.floor_type_to_groups) do
                    for _, group in ipairs(group_list) do
                        -- Set max for spawner_ghost to 1 in all relevant groups
                        if group.enemy_infos then
                            for _, enemy_info in ipairs(group.enemy_infos) do
                                if enemy_info.unit_path == "spawner_ghost" and enemy_info.max then
                                    for k in pairs(enemy_info.max) do
                                        enemy_info.max[k] = 1
                                    end
                                end
                            end
                        end
                        if group.is_spawner and not group.can_spawn_in_corridors then
                            local allow = true
                            if env_name == "d01_caves" then
                                -- Exclude t1 spawners in caves
                                if group.enemy_infos then
                                    for _, enemy_info in ipairs(group.enemy_infos) do
                                        if enemy_info.unit_path and string.find(enemy_info.unit_path, "_t1") then
                                            allow = false
                                            break
                                        end
                                    end
                                end
                            end
                            if allow then
                                group.can_spawn_in_corridors = true
                            end
                        end
                    end
                end
            end
        end

        -- Set max for spawner_ghost to 1 in all groups
        if result and result[4] then
            for _, env in pairs(result[4]) do
                for _, group_list in pairs(env.floor_type_to_groups) do
                    for _, group in ipairs(group_list) do
                        if group.enemy_infos then
                            for _, enemy_info in ipairs(group.enemy_infos) do
                                if type(enemy_info) == "table" and type(enemy_info.unit_path) == "string" and type(enemy_info.max) == "table" then
                                    if enemy_info.unit_path == "spawner_ghost" then
                                        for k, v in pairs(enemy_info.max) do
                                            if type(v) == "number" then
                                                enemy_info.max[k] = 1
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return result
end)

