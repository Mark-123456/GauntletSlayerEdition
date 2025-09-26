-- =================================================================================================
-- Author: SavageDuck26
-- Version: 3.3
-- Purpose: Makes urns and goldrocks drops random things (Barrels, skullcoins, potions, stones, keys.)
-- =================================================================================================

-- LAVA CRATES CANNOT BE CHANGED. THEY INSTA-CRASH THE GAME IF MODIFIED.
-- This note above should be correct. However it's not. I don't know why, for some reason now it works.
-- I have learned that the lava_metalbox uses the goldrock as a base, that's why it works now.

local MOD_NAME = "RandomUrns"

print("[" .. MOD_NAME .. "] Ever played Vase Breaker from Plants vs Zombies?")

is_host_urns = false

-- Hook urn settings to use our pre-defined custom drops  
Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)

    if path == "gui/screen_main_menu_ui" and result then
        is_host_urns = false
    end

    if path == "gui/popup_hosting_lobby_ui" and result then
        is_host_urns = true
    end

    if path == "props/smashable_generic" and is_host_urns then
        result.on_death_authorative = function (unit, is_local_hit, hit, component)
            -- Get the unit's path to determine what it is
            local unit_path = Unit.get_data(unit, "unit_path") or ""
            
            -- Check if this is one of our lava props
            if string.match(unit_path, "props/d01_lava/lava_torture_device_01") or
               string.match(unit_path, "props/d01_lava/lava_weapon_rack_01") or
               string.match(unit_path, "props/d01_lava/vase") or
               -- ======================================================================
               string.match(unit_path, "props/d01_caves/spideregg_01") or
               -- ======================================================================
               string.match(unit_path, "props/d01_common/box_small_01") then
                
                if math.random() <= 0.45 then -- Chance to drop something
                    local drops = {
                        "gameobjects/carry/carry_barrel_lava",
                        "gameobjects/potions/potion_blue",
                        "gameobjects/carry/elemental_haste",
                        "gameobjects/carry/elemental_heal",
                    }
                    local entity_spawner = FlowCallbacks.state_game.entity_spawner
                    local drop = drops[math.random(#drops)]
                    local position = Unit.world_position(unit, 0)
                    local rotation = Unit.world_rotation(unit, 0)
                    local parent_id = EntityAux.go_id(unit)
                    local dropped_unit = entity_spawner:spawn_entity(drop, position, rotation, parent_id)
                    Unit.set_data(dropped_unit, "is_dropped", true)
                    Unit.flow_event(dropped_unit, "on_dropped")
                    NetworkUnitSynchronizer:add(dropped_unit)
                end
                -- =====================================================================
            else
                -- Default behavior for other smashable objects
                local drops = {
                    "gameobjects/keys/small", -- Keep chance low
                    -- ==============================
                    "gameobjects/gold/pile_small", -- 1
                    "gameobjects/gold/pile_small", -- 2
                    "gameobjects/gold/pile_small", -- 3
                    "gameobjects/gold/pile_small", -- 4
                    "gameobjects/gold/pile_small", -- 5
                    "gameobjects/gold/pile_small", -- 6
                    "gameobjects/gold/pile_small", -- 7
                    -- ==============================
                    "gameobjects/gold/pile_medium", -- 1
                    "gameobjects/gold/pile_medium", -- 2
                    "gameobjects/gold/pile_medium", -- 3
                    "gameobjects/gold/pile_medium", -- 4
                    "gameobjects/gold/pile_medium", -- 5
                    -- ==============================
                    "gameobjects/gold/pile_large", -- 1
                    "gameobjects/gold/pile_large", -- 2
                }
                local entity_spawner = FlowCallbacks.state_game.entity_spawner
                local drop = drops[math.random(#drops)]
                local position = Unit.world_position(unit, 0)
                local rotation = Unit.world_rotation(unit, 0)
                entity_spawner:spawn_entity(drop, position, rotation)
            end
        end
    end

    if path == "gameobjects/gold/urn" and is_host_urns then
        result.on_death_authorative = function (unit, is_local_hit, hit, component)
            local drops = {
                "gameobjects/carry/carry_barrel_crypt",
                "gameobjects/potions/potion_blue",
                "gameobjects/carry/elemental_haste",
                "gameobjects/carry/elemental_heal",
            }
            local entity_spawner = FlowCallbacks.state_game.entity_spawner
            local drop = drops[math.random(#drops)]
            local position = Unit.world_position(unit, 0)
            local rotation = Unit.world_rotation(unit, 0)
            entity_spawner:spawn_entity(drop, position, rotation)
        end
    end

    if path == "gameobjects/gold/goldrock" and is_host_urns then
        result.on_death_authorative = function (unit, is_local_hit, hit, component)
            local drops = {
                "gameobjects/carry/carry_barrel_lava",
                "gameobjects/potions/potion_blue",
                "gameobjects/carry/elemental_haste",
                "gameobjects/carry/elemental_heal",
            }
            local entity_spawner = FlowCallbacks.state_game.entity_spawner
            local drop = drops[math.random(#drops)]
            local position = Unit.world_position(unit, 0)
            local rotation = Unit.world_rotation(unit, 0)
            entity_spawner:spawn_entity(drop, position, rotation)
        end
    end

    if path == "props/d01_caves/cart_smashable" then
        result.on_death_authorative = function (unit, is_local_hit, hit, component)
            local drops = {
                "gameobjects/potions/potion_blue",
            }
            local entity_spawner = FlowCallbacks.state_game.entity_spawner
            local drop = drops[math.random(#drops)]
            local position = Unit.world_position(unit, 0)
            local rotation = Unit.world_rotation(unit, 0)
            entity_spawner:spawn_entity(drop, position, rotation)
        end
    end

    return result
end)