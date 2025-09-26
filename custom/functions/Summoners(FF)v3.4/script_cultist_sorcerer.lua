-- =================================================================================================
-- Author: SavageDuck26
-- Purpose: Adds spawning abilities to Cultist Sorcerer
-- =================================================================================================

local MOD_NAME = "SummonerCulistSorcerer"

local is_host_summoners = false

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)

    if path == "gui/screen_main_menu_ui" and result then
        is_host_summoners = false
    end

    if path == "gui/popup_hosting_lobby_ui" and result then
        is_host_summoners = true
    end

    if path == "characters/cultist_sorcerer/cultist_sorcerer" and result and is_host_summoners == true then
        if result.ability_selection then
            result.ability_selection.shadow_serpent = {
                cooldown = 15,
                max_distance = 20,
                min_distance = 3,
                weight = 1,
            }

            result.ability_selection.shield_spawner = {
                cooldown = 1000,
                range = 12,
                target_allies = true,
                use_target_unit = true,
                weight = 3,
                initial_cooldown = {
                    15,
                    30,
                },
                target_func = StateAux.get_random_target,
                predicates = {
                    closure(StateAux.predicate_faction, FactionComponent.faction_mask("spawner")),
                    function (component, unit, context, target_unit)
                        return not Unit.get_data(target_unit, "spawner_marked")
                    end,
                    StateAux.predicate_line_of_sight_to_target,
                    function (component, unit, context, target_unit)
                        local state = EntityAux.state_interface(target_unit, "i_damage_receiver")
                        local hitpoint_ratio = state.hitpoints / state.max_hitpoints
                        local hp_limit = 0.75

                        return hitpoint_ratio <= hp_limit
                    end,
                },
            }
        end

        if result.abilities then
            result.abilities.shadow_serpent = {
                animation = "ability_shadowserpent",
                duration = 75,
                rotation_lock_start = 30,
                flow_events = {
                    {
                        event_name = "on_shadowserpent_windup",
                        time = 0,
                    },
                    {
                        event_name = "on_shadowserpent_cast",
                        time = 50,
                    },
                },
                events = {
                    {
                        amplitude = 80,
                        angle = 0,
                        angular_frequency = 0.5,
                        event_start = 50,
                        hit_react = "push",
                        max_distance = 50,
                        node_use_root_rotation = true,
                        radius = 0.4,
                        speed = 10,
                        stagger_origin_type = "direction",
                        type = "projectile_serpent",
                        unit_path = "cultist_sorcerer_projectile",
                        damage_amount = 16,
                        origin = {
                            x = -0.1,
                            y = 1.5,
                            z = 0,
                        },
                        phase_offset = math.pi / 2,
                    },
                    {
                        amplitude = 80,
                        angle = 0,
                        angular_frequency = 0.5,
                        event_start = 50,
                        hit_react = "push",
                        max_distance = 50,
                        node_use_root_rotation = true,
                        radius = 0.4,
                        speed = 10,
                        stagger_origin_type = "direction",
                        type = "projectile_serpent",
                        unit_path = "cultist_sorcerer_projectile",
                        damage_amount = 16,
                        origin = {
                            x = -0.1,
                            y = 1.5,
                            z = 0,
                        },
                        phase_offset = -math.pi / 2,
                    },
                },
                on_enter = {
                    custom_callback = function(component, unit, ability)
                        if math.random() < 0.50 then
                            local position = Unit.world_position(unit, 0)
                            local rotation = Unit.world_rotation(unit, 0)
                            local angle = math.random() * 2 * math.pi
                            local distance = 2 + math.random() * 3
                            local offset_x = math.cos(angle) * distance
                            local offset_y = math.sin(angle) * distance
                            local spawn_position = Vector3(position.x + offset_x, position.y + offset_y, position.z)
                            component.entity_spawner:spawn_entity(
                                "characters/cultist_armor/cultist_armor",
                                spawn_position,
                                rotation,
                                nil,
                                { spawn_info_key = "default" }
                            )
                        end
                    end,
                },
            }

            result.abilities.shield_spawner = {
                animation = "ability_shield",
                mode = "infinite",
                on_enter = {
                    flow_event = "on_shield_spawner_start",
                    custom_callback = function (component, unit, ability)
                        if math.random() < 0.50 then
                            local shielding_effect = "effects/cha_cultist_sorcerer_shielding"
                            local world = component.world_proxy:get_world()

                            ability.custom_start_time = _G.GAME_TIME

                            Unit.set_data(ability.target_unit, "spawner_marked", true)

                            ability.shielding_id = World.create_particles(world, shielding_effect, Unit.world_position(ability.target_unit, 0))
                            
                            local position = Unit.world_position(unit, 0)
                            local rotation = Unit.world_rotation(unit, 0)
                            component.entity_spawner:spawn_entity("characters/demon_heavy/demon_heavy", position, rotation, nil, {
                                spawn_info_key = "default",
                            })
                        end
                    end,
                },
                on_exit = {
                    animation_event = "move",
                    flow_event = "on_shield_spawner_stop",
                    custom_callback = function (component, unit, ability)
                        local world = component.world_proxy:get_world()

                        World.destroy_particles(world, ability.shielding_id)

                        if ability.target_unit then
                            Unit.set_data(ability.target_unit, "spawner_marked", false)
                        end
                    end,
                },
                custom_update = function (component, unit, context, ability, dt)
                    if not EntityAux.owned(unit) then
                        return
                    end

                    local target_unit = ability.target_unit

                    if not DamageReceiverComponent.is_alive(target_unit) then
                        EntityAux.queue_command_master(unit, component.name, "interrupt")

                        return
                    end
                end,
                events = {
                    {
                        beam_effect = "effects/cha_cultist_sorcerer_shielding_beam",
                        event_start = 15,
                        length_max = 0.5,
                        length_min = 0,
                        node = "j_l_hand_attach",
                        pass_through_damageable = true,
                        target_type = "target_unit",
                        beam_target_offset = {
                            x = 0,
                            y = 0,
                            z = 1,
                        },
                        on_enter_custom = CommonEventsAux.beam_on_enter,
                        custom_update = CommonEventsAux.beam_update,
                        on_valid_hit = {
                            custom_callback = function (ability_event_handler, event, hit)
                                if EntityAux.owned(event.target_unit) then
                                    local t = TempTableFactory:get_map("resistance_id", "all", "type", "immune")

                                    EntityAux.call_master(event.target_unit, "resistance", "set_resistance", t)
                                end
                            end,
                        },
                        on_exit_custom = function (ability_event_handler, event)
                            CommonEventsAux.beam_on_exit(ability_event_handler, event)

                            if Unit.alive(event.target_unit) and EntityAux.owned(event.target_unit) then
                                local t = TempTableFactory:get_map("resistance_id", "all", "type", nil)

                                EntityAux.call_master(event.target_unit, "resistance", "set_resistance", t)
                            end
                        end,
                    },
                },
            }
        end
    end

    return result
end)