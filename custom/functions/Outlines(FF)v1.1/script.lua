-- =================================================================================================
-- Author: SavageDuck26
-- Version: 1.1
-- Purpose: Makes player outlines always visible through walls
-- =================================================================================================

local MOD_NAME = "Outlines"

print("[" .. MOD_NAME .. "] Adding a little fixer upper.")

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local args = {...}
    local result = orig(path, unpack(args))
    
    if path == "lua/components/avatar_component" and AvatarComponent then
        -- print("[" .. MOD_NAME .. "] Hooking AvatarComponent for permanent outlines...")
        
        -- Hook the update_slaves function to constantly refresh outlines
        if AvatarComponent.update_slaves then
            local original_update_slaves = AvatarComponent.update_slaves
            AvatarComponent.update_slaves = function(self, entities, dt)
                -- Call original function first
                original_update_slaves(self, entities, dt)
                
                -- Force all avatars to have active outlines
                for unit, context in pairs(entities) do
                    if context and context.state then
                        -- Keep refreshing the outline boost constantly
                        context.state.outline_boost_time = GAME_TIME
                        context.state.outline_activation = 1  -- Force full activation
                    end
                end
            end
            -- print("[" .. MOD_NAME .. "] Successfully hooked update_slaves")
        end
        
        -- Also hook the hit function as backup
        if AvatarComponent.call_slave_hit then
            local original_call_slave_hit = AvatarComponent.call_slave_hit
            AvatarComponent.call_slave_hit = function(self, unit, context, hit)
                -- Call original function first
                original_call_slave_hit(self, unit, context, hit)
                
                -- Force outline to always be active
                if context and context.state then
                    context.state.outline_boost_time = GAME_TIME
                    context.state.outline_activation = 1
                end
            end
            -- print("[" .. MOD_NAME .. "] Successfully hooked call_slave_hit")
        end
    end
    
    return result
end)