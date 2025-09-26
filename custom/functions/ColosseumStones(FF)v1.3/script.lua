-- =================================================================================================
-- Author: SavageDuck26, Hoyt, Skapp (Without Hoyt's code from Bmod, this mod would not be done)
-- Version: 1.3
-- Purpose: Replace normal spawners with colosseum stone spawners
-- =================================================================================================

local MOD_NAME = "ColosseumStones"

print("[" .. MOD_NAME .. "] Shuffling some chaos into the stones.")

local CLUSTER_RADIUS = 4

-- List of endless spawners to replace (short paths, matching original unit_path format)
local endless_spawners = {
    "spawner_caves_grunt",
    "spawner_caves_grunt_t1", 
    "spawner_caves_orc",
    "spawner_caves_orc_t1",
    "spawner_crypt_mummy",
    "spawner_crypt_mummy_t1",
    "spawner_crypt_skeleton",
    "spawner_crypt_skeleton_t1",
    "spawner_lava_cultist",
    "spawner_lava_cultist_t1",
    "spawner_lava_daemon",
    "spawner_lava_daemon_t1",
    "spawner_ghost"
}

-- List of colosseum stone spawners to replace them with (short paths)
local colosseum_spawners = {
    "spawner_beam",
    "spawner_exploding",
    "spawner_freeze_nova",
    "spawner_mortar",
    "spawner_twister"
}
-- "spawner_poison_launcher",

-- Create a lookup table for fast checking
local endless_spawners_set = {}
for _, spawner in ipairs(endless_spawners) do
    endless_spawners_set[spawner] = true
end

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)
    
    if path == "lua/managers/procedural_spawning_manager" then

        Mods.hook:set(MOD_NAME, "ProceduralSpawningManager.spawn_at_point",
            function(orig, self, spawn_point, setup_info)  -- Added orig to match other mod's pattern
                
                -- Safety check: Ensure spawn_point and its properties are valid
                if not spawn_point or not spawn_point.group or not spawn_point.group.enemy_infos or type(spawn_point.group.enemy_infos) ~= "table" then
                    return  -- Exit early to prevent crash
                end
                
                local enemy_infos = table.clone(spawn_point.group.enemy_infos)
                local is_spawner = spawn_point.group.is_spawner

                for _, enemy_info in ipairs(enemy_infos) do
                    enemy_info.left_to_spawn = math.interpolate_increasing(enemy_info.max, PlayerManager:num_players())
                end

                local position = Vector3Aux.unbox(spawn_point.position)

                while #enemy_infos > 0 do
                    local index = math.random(#enemy_infos)
                    local random_pick = enemy_infos[index]
                    local remove_me = true

                    if is_spawner or random_pick.is_death then
                        local entity_spawner = FlowCallbacks.state_game.entity_spawner
                        
                        -- Check if this spawner is in the endless_spawners list
                        if endless_spawners_set[random_pick.unit_path] then
                            -- Replace with a random colosseum spawner
                            local random_colosseum = colosseum_spawners[math.random(#colosseum_spawners)]
                            
                            -- Inherit enemy info: Get original spawner's settings and apply to setup_info
                            local spawner_wave_selection_orig = setup_info.spawner_wave_selection
                            local spawner_settings = nil
                            if _G.SHORT_PATHS and _G.SHORT_PATHS[random_pick.unit_path] then
                                local success, settings = pcall(LuaSettingsManager.get_settings_by_settings_path, LuaSettingsManager, _G.SHORT_PATHS[random_pick.unit_path])
                                if success then
                                    spawner_settings = settings
                                end
                            end
                            if spawner_settings then
                                setup_info.spawner_wave_selection = spawner_settings.spawner_wave_selection
                            end
                            
                            entity_spawner:spawn_entity(random_colosseum, position, Quaternion.identity(), nil, setup_info)
                            
                            -- Restore original spawner_wave_selection
                            setup_info.spawner_wave_selection = spawner_wave_selection_orig
                        else
                            entity_spawner:spawn_entity(random_pick.unit_path, position, Quaternion.identity(), nil, setup_info)
                        end
                    else
                        local adjusted_position = QueryManager:query_position_in_hollow_disc(position, 0, CLUSTER_RADIUS, 0.5)
                        AIManager:spawn_monster(random_pick.unit_path, adjusted_position, Quaternion.identity(), nil, setup_info)
                    end

                    random_pick.left_to_spawn = random_pick.left_to_spawn - 1
                    remove_me = random_pick.left_to_spawn <= 0

                    if remove_me then
                        table.remove(enemy_infos, index)
                    end
                end
            end)
        
    end
    if path == "gameobjects/spawners/spawner_beam" and result then
        local BEAM_DAMAGE = 8 -- 20 is base
        if result.abilities.beam_event_data.damage_amount then
            result.abilities.beam_event_data.damage_amount = BEAM_DAMAGE
        end

        if result.abilities.beam_event_data.length_max then
            result.abilities.beam_event_data.length_max = 10 -- 30 is base
        end
    end
    return result
end)