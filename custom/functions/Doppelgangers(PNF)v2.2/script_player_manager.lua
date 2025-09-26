-- =================================================================================================
-- Author: SavageDuck26, Skapp
-- Purpose: Player manager hooks for Doppelgangers mod
-- =================================================================================================

local MOD_NAME = "DoppelPlayerManager"

-- Global player_manager toggle (set by main script)
player_manager_toggle = player_manager_toggle ~= false -- default to true unless set false

-- Hook the require function to modify classes after they're loaded
Mods.hook:set(MOD_NAME .. "_player_manager", "require", function(orig, path, ...)
    local result = orig(path, ...)
    -- Only run player_manager code if player_manager_toggle is true
    if player_manager_toggle and path == "foundation/lua/player/player_manager" and PlayerManager then
        -- Store original functions
        local original_register_local_avatar_unit = PlayerManager.register_local_avatar_unit
        local original_link_avatar = PlayerManager.link_avatar
        local original_get_player_info_by_avatar_type = PlayerManager.get_player_info_by_avatar_type
        -- Override register_local_avatar_unit - keep it simple like original
        PlayerManager.register_local_avatar_unit = function(self, player_go_id, avatar_unit)
            local info = self.player_infos[player_go_id]
            if not info then
                return
            end
            -- Use original approach - just call the master component and link
            EntityAux.call_master(info.player_unit, "player", "set_avatar", avatar_unit)
            self:link_avatar(player_go_id, avatar_unit)
        end
        -- Override link_avatar - simplified to match original game approach
        PlayerManager.link_avatar = function(self, player_unit_or_go_id, avatar_unit)
            local player_go_id = type(player_unit_or_go_id) == "number" and player_unit_or_go_id or self.entity_storage:go_id(player_unit_or_go_id)
            local player_info = self.player_infos[player_go_id]
            if not player_info then
                return
            end
            -- Clean up previous association (like original)
            if player_info.avatar_go_id then
                self.avatar_go_id_to_player[player_info.avatar_go_id] = nil
            end
            -- Link new avatar (like original)
            if Unit.alive(avatar_unit) then
                local avatar_go_id = self.entity_storage:go_id(avatar_unit)
                self.avatar_go_id_to_player[avatar_go_id] = player_info
                player_info.avatar_unit = avatar_unit
                player_info.avatar_go_id = avatar_go_id
                self.event_delegate:trigger("on_player_avatar_linked", player_go_id, avatar_unit)
            else
                player_info.avatar_unit = nil
                player_info.avatar_go_id = nil
                self.event_delegate:trigger("on_player_avatar_unlinked", player_go_id)
            end
        end
        -- Override get_player_info_by_avatar_type to return first matching player (maintain compatibility)
        PlayerManager.get_player_info_by_avatar_type = function(self, avatar_type)
            if not self.player_infos then
                return original_get_player_info_by_avatar_type(self, avatar_type)
            end
            -- Return the first matching player to maintain compatibility with existing code
            for go_id, info in self:players_iterator() do
                if info and info.avatar_type == avatar_type then
                    return info -- Return first match like original function
                end
            end
            return nil -- No match found
        end
        -- Minimal override of get_player_info_by_avatar - keep it as close to original as possible
        local original_get_player_info_by_avatar = PlayerManager.get_player_info_by_avatar
        PlayerManager.get_player_info_by_avatar = function(self, avatar_unit)
            return original_get_player_info_by_avatar(self, avatar_unit)
        end
        -- Minimal override of get_player_info_by_avatar_go_id - keep it simple like original
        local original_get_player_info_by_avatar_go_id = PlayerManager.get_player_info_by_avatar_go_id  
        PlayerManager.get_player_info_by_avatar_go_id = function(self, avatar_go_id)
            return original_get_player_info_by_avatar_go_id(self, avatar_go_id)
        end
        -- Override on_entity_unregistering to trigger events for ALL duplicate characters
        local original_on_entity_unregistering = PlayerManager.on_entity_unregistering
        PlayerManager.on_entity_unregistering = function(self, unit, go_id)
            if self.player_infos[go_id] then
                self:unregister_player(unit)
            elseif self.avatar_go_id_to_player[go_id] then
                local found_duplicates = false
                for player_go_id, info in self:players_iterator() do
                    if info.avatar_unit == unit then
                        self.unregistering_avatars[unit] = go_id
                        self.event_delegate:trigger("on_player_avatar_unregistering", unit, info)
                        found_duplicates = true
                    end
                end
                if not found_duplicates then
                    original_on_entity_unregistering(self, unit, go_id)
                end
            end
        end
        -- Override on_entity_unregistered to handle multiple players with same avatar
        local original_on_entity_unregistered = PlayerManager.on_entity_unregistered
        PlayerManager.on_entity_unregistered = function(self, unit)
            local go_id = self.unregistering_avatars[unit]
            if go_id then
                for player_go_id, info in self:players_iterator() do
                    if info.avatar_unit == unit then
                        info.avatar_unit = nil
                    end
                end
                self.avatar_go_id_to_player[go_id] = nil
                self.unregistering_avatars[unit] = nil
            end
        end
        -- Override teardown to safely handle duplicate character cleanup
        local original_teardown = PlayerManager.teardown
        PlayerManager.teardown = function(self)
            -- Only clean up references to dead avatar units to prevent crashes
            if self.player_infos then
                for go_id, info in pairs(self.player_infos) do
                    if info and info.avatar_unit and not Unit.alive(info.avatar_unit) then
                        info.avatar_unit = nil
                    end
                end
            end
            -- Call original teardown
            original_teardown(self)
        end
    end
    return result
end)

