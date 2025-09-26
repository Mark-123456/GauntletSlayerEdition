-- =================================================================================================
-- Author: SavageDuck26
-- Purpose: Adds spawning abilities to Mummy Priest
-- =================================================================================================

local MOD_NAME = "SummonerMummyPriest"

local is_host_summoners = false

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)

    if path == "gui/screen_main_menu_ui" and result then
        is_host_summoners = false
    end

    if path == "gui/popup_hosting_lobby_ui" and result then
        is_host_summoners = true
    end

    if path == "characters/mummy_priest/mummy_priest" and result and is_host_summoners == true then
        if result.ability_selection then
            -- Replace bloat with spawn_mummy (does both bloat + summon giant mummy)
            result.ability_selection.bloat = {
                cooldown = 55,
                range = 13,
                target_allies = true,
                use_target_unit = true,
                weight = 5,
                target_func = StateAux.get_random_target,
                predicates = {
                    closure(StateAux.predicate_unit_type, "characters/mummy_risen/mummy_risen"),
                },
                initial_cooldown = {
                    5,
                    10,
                }
            }
            -- Add a new ability selection for fireball
            result.ability_selection.priest_fireball = {
                cooldown = 8,
                max_distance = 16,
                min_distance = 1,
                use_target_unit = true,
                weight = 1,
            }
        end

        if result.abilities then
            result.abilities.priest_fireball = {
                animation = "attack_normal",
                duration = 40,
                rotation_lock_start = 20,
                events = {
                    {
                        angle = 0,
                        damage_type = "pierce",
                        effect_type = "fire",
                        event_start = 19,
                        inherit_from = "default_event_data",
                        radius = 0.4,
                        speed = 8,
                        speed_multiplier = 1.2,
                        stagger_origin_type = "direction",
                        type = "projectile",
                        unit_path = "characters/mummy_priest/mummy_priest_bolt",
                        damage_amount = 16,
                        origin = {
                            x = 0.3,
                            y = 1,
                            z = 0,
                        },
                        hit_react = "poke",
                    },
                },
            }

            -- bloat that ALSO summons enemies
            result.abilities.bloat = {
                animation = "ability_bloat",
                duration = 60,
                rotation_lock_start = 0,
                flow_events = {
                    {
                        event_name = "cast_transform",
                        time = 1,
                    },
                },
                events = {
                    {
                        event_duration = 1,
                        event_start = 50,
                        target_type = "target_unit",
                        on_enter_custom = function (event_handler, event)
                            local unit = event.owner_unit

                            if not EntityAux.owned(unit) then
                                return
                            end

                            if not Unit.alive(event.target_unit) then
                                return
                            end

                            local target_unit = event.target_unit
                            local position = Unit.world_position(target_unit, 0)
                            local rotation = Unit.world_rotation(target_unit, 0)
                            local unit_path = "characters/mummy_bloated/mummy_bloated"
                            local entity = event_handler.entity_spawner:spawn_entity(unit_path, position, rotation, nil, {
                                spawn_info_key = "default",
                            })

                            event_handler.ability_component.entity_spawner:despawn_entity(target_unit)
                            
                            if math.random() < 0.75 then
                                local enemy1_position = Unit.world_position(unit, 0)
                                local enemy1_rotation = Unit.world_rotation(unit, 0)
                                local enemy1_entity = event_handler.entity_spawner:spawn_entity("characters/skeleton_warrior/skeleton_warrior", enemy1_position, enemy1_rotation, nil, {
                                    spawn_info_key = "default",
                                })
                            end
                            if math.random() < 0.15 then
                                local enemy2_position = Unit.world_position(unit, 0)
                                local enemy2_rotation = Unit.world_rotation(unit, 0)
                                local enemy2_entity = event_handler.entity_spawner:spawn_entity("characters/necromancer/necromancer", enemy2_position, enemy2_rotation, nil, {
                                    spawn_info_key = "default",
                                })
                            end
                        end,
                    },
                },
            }
        end
    end

    return result
end)