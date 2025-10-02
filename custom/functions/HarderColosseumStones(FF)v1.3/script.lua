-- =================================================================================================
-- Author: SavageDuck26
-- Version: 1.3
-- Purpose: Replace normal spawners with colosseum stone spawners
-- =================================================================================================

local MOD_NAME = "HarderColosseumStones"

print("[" .. MOD_NAME .. "] Stones Overclocked.")

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)
    
    if path == "gameobjects/spawners/spawner_beam" and result then

        local BEAM_DAMAGE = 5 -- 20 is base
        if result.abilities.beam_event_data.damage_amount then
            result.abilities.beam_event_data.damage_amount = BEAM_DAMAGE
            print("[" .. MOD_NAME .. "] Beam Damage adjusted.")
        end

        if result.abilities.beam_event_data.length_max then
            result.abilities.beam_event_data.length_max = 10 -- 30 is base
            print("[" .. MOD_NAME .. "] Beam Length adjusted.")
        end
        
        result.on_entity_registered = function(unit)
            if EntityAux.owned(unit) and EntityAux.has_component(unit, "ability") then
                local command = {
                    ability_name = "spawned",
                }
                EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
            end
            Game.scheduler:repeat_action(8, function()  -- 10 is base
                if EntityAux.owned(unit) and DamageReceiverComponent.is_alive(unit) and EntityAux.is_alive_entity(unit) then
                    local command = {
                        ability_name = "beam",
                    }
                    EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
                end
            end)
        end
    end
    -- ==========================================================================================================
    if path == "gameobjects/spawners/spawner_exploding" and result then
        result.on_entity_registered = function(unit)
            if EntityAux.owned(unit) and EntityAux.has_component(unit, "ability") then
                local command = {
                    ability_name = "spawned",
                }
                EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
            end
            Game.scheduler:repeat_action(10, function()  -- 10 is base
                if EntityAux.owned(unit) and DamageReceiverComponent.is_alive(unit) and EntityAux.is_alive_entity(unit) then
                    local command = TempTableFactory:get_map("ability_name", "effects")
                    EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
                end
            end)
            Game.scheduler:repeat_action(15, function()  -- 10 is base
                if EntityAux.owned(unit) and DamageReceiverComponent.is_alive(unit) and EntityAux.is_alive_entity(unit) then
                    local time_in_seconds = 2
                    Game.scheduler:delay_action(time_in_seconds, function()
                        if Unit.alive(unit) then
                            local command = TempTableFactory:get_map("ability_name", "reactive_explosion")
                            EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
                        end
                    end)
                end
            end)
        end
    end
    -- ==========================================================================================================
    if path == "gameobjects/spawners/spawner_freeze_nova" and result then
        result.on_entity_registered = function(unit)
            if EntityAux.owned(unit) and EntityAux.has_component(unit, "ability") then
                local command = {
                    ability_name = "spawned",
                }
                EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
            end
            Game.scheduler:repeat_action(8, function()  -- 8 is base
                if EntityAux.owned(unit) and DamageReceiverComponent.is_alive(unit) and EntityAux.is_alive_entity(unit) then
                    local command = {
                        ability_name = "freeze_nova",
                    }
                    EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
                end
            end)
        end
    end
    -- ==========================================================================================================
    if path == "gameobjects/spawners/spawner_mortar" and result then
        result.ability_selection.mortar_mine.cooldown = 8  -- 8 is base
    end
    -- ==========================================================================================================
    if path == "gameobjects/spawners/spawner_poison_launcher" and result then
        result.ability_selection.gas_projectile.cooldown = 8  -- 8 is base
    end
    -- ==========================================================================================================
    if path == "gameobjects/spawners/spawner_twister" and result then
        result.on_entity_registered = function(unit)
            if EntityAux.owned(unit) and EntityAux.has_component(unit, "ability") then
                local command = {
                    ability_name = "spawned",
                }
                EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
            end
            Game.scheduler:repeat_action(10, function()  -- 6 is base
                if EntityAux.owned(unit) and DamageReceiverComponent.is_alive(unit) and EntityAux.is_alive_entity(unit) then
                    local command = {
                        ability_name = "summon_twister",
                    }
                    EntityAux.queue_command_master(unit, "ability", "execute_ability", command)
                end
            end)
        end
    end
    return result
end)