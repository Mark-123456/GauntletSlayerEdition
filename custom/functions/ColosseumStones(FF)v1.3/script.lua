-- =================================================================================================
-- Author: SavageDuck26, Hoyt, Skapp (Without Hoyt's code from Bmod, this mod would not be done)
-- Version: 1.3
-- Purpose: Replace normal spawners with colosseum stone spawners
-- =================================================================================================

local MOD_NAME = "ColosseumStones"

print("[" .. MOD_NAME .. "] Shuffling some chaos into the stones.")

local CLUSTER_RADIUS = 4

-- Replacement chance   
local REPLACEMENT_CHANCE = 0.80

-- Stats for diagnostics
local stats = {
    total_matched_spawners = 0,
    replaced_total = 0,
    left_original = 0,
    replaced_by = {} -- map unit_path -> count
}

local function print_stats()
    print("[" .. MOD_NAME .. "] Stats: matched_spawners=" .. tostring(stats.total_matched_spawners) ..
          " replaced=" .. tostring(stats.replaced_total) .. " left_original=" .. tostring(stats.left_original))
    for k, v in pairs(stats.replaced_by) do
        print("[" .. MOD_NAME .. "]   replaced_by[" .. k .. "] = " .. tostring(v))
    end
end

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

-- List of colosseum stone spawners to replace them with (short paths + weights)
local colosseum_spawners = {
    { unit_path = "spawner_beam",        weight = 10 },
    { unit_path = "spawner_exploding",   weight = 25 },
    { unit_path = "spawner_freeze_nova", weight = 20 },
    { unit_path = "spawner_mortar",      weight = 25 },
    { unit_path = "spawner_twister",     weight = 20 }
}

-- Create a lookup table for fast checking
local endless_spawners_set = {}
for _, spawner in ipairs(endless_spawners) do
    endless_spawners_set[spawner] = true
end

local function pick_weighted_spawner(list)
    local total = 0
    for _, v in ipairs(list) do total = total + (v.weight or 1) end
    local r = math.random() * total
    local acc = 0
    for _, v in ipairs(list) do
        acc = acc + (v.weight or 1)
        if r <= acc then return v.unit_path end
    end
    return list[#list].unit_path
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
                            -- Count this matched spawner for diagnostics
                            stats.total_matched_spawners = stats.total_matched_spawners + 1

                            -- Decide whether to replace this spawner or leave original
                            if math.random() < REPLACEMENT_CHANCE then
                                -- Pick a colosseum spawner via weighted odds
                                local random_colosseum = pick_weighted_spawner(colosseum_spawners)
                                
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

                                -- Update diagnostics: track what replaced this spawner
                                stats.replaced_total = stats.replaced_total + 1
                                stats.replaced_by[random_colosseum] = (stats.replaced_by[random_colosseum] or 0) + 1
                                print("[" .. MOD_NAME .. "] Replaced '" .. random_pick.unit_path .. "' -> '" .. random_colosseum .. "' at " ..
                                      tostring(position.x) .. "," .. tostring(position.y) .. "," .. tostring(position.z))
                            else
                                -- Not replacing this time, spawn the original spawner
                                entity_spawner:spawn_entity(random_pick.unit_path, position, Quaternion.identity(), nil, setup_info)
                                stats.left_original = stats.left_original + 1
                                print("[" .. MOD_NAME .. "] Left original spawner '" .. random_pick.unit_path .. "' at " ..
                                      tostring(position.x) .. "," .. tostring(position.y) .. "," .. tostring(position.z))
                            end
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

                -- Print stats for diagnostics
                print_stats()
            end)
        
    end
   -- if path == "gameobjects/spawners/spawner_beam" and result then
   --     local BEAM_DAMAGE = 4 -- 20 is base
   --    if result.abilities.beam_event_data.damage_amount then
   --         result.abilities.beam_event_data.damage_amount = BEAM_DAMAGE
   --     end

   --     if result.abilities.beam_event_data.length_max then
   --         result.abilities.beam_event_data.length_max = 10 -- 30 is base
   --     end
   -- end
    return result
end)