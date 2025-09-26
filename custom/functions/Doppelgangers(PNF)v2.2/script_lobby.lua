-- =================================================================================================
-- Author: SavageDuck26, Skapp
-- Purpose: Team preview/lobby hooks for Doppelgangers mod
-- =================================================================================================

local MOD_NAME = "DoppelLobby"

-- Hook the require function to modify classes after they're loaded

-- Global lobby toggle (set by main script)
lobby_toggle = lobby_toggle ~= false -- default to true unless set false

Mods.hook:set(MOD_NAME .. "_lobby", "require", function(orig, path, ...)
    local result = orig(path, ...)
    -- Only run lobby code if lobby_toggle is true
    if lobby_toggle and path == "lua/menu/team_preview" and TeamPreview then
        -- print("[" .. MOD_NAME .. "] team_preview.lua loaded - overriding functions to allow duplicates")
        -- Store the original functions
        local original_is_assigned = TeamPreview.is_assigned
        local original_assign_any_hero_to = TeamPreview.assign_any_hero_to
        local original_assign_any_hero = TeamPreview.assign_any_hero
        local original_assign_hero_to_pos = TeamPreview.assign_hero_to_pos
        local original_get_locked_hero_named = TeamPreview.get_locked_hero_named
        local original_has_any_locked_hero = TeamPreview.has_any_locked_hero
        local original_assign_hero = TeamPreview.assign_hero
        local original_on_changed = TeamPreview.on_changed
        -- Override is_assigned to always return false (allowing duplicates)
        TeamPreview.is_assigned = function(self, hero_name, locked)
            return false -- Always allow hero selection regardless of host
        end
        -- Override get_locked_hero_named to prevent hero selection restriction
        TeamPreview.get_locked_hero_named = function(self, name)
            return nil -- Always prevents hero selection restriction
        end
        -- Override has_any_locked_hero to always allow hero selection
        TeamPreview.has_any_locked_hero = function(self, peer_id)
            return false -- Always allow hero selection
        end
        -- Override on_changed to prevent network sync conflicts when duplicates exist
        TeamPreview.on_changed = function(self)
            -- Call original but suppress any duplicate validation
            if self.event_delegate then
                self.event_delegate:trigger("on_team_preview_changed")
            end
            -- Force network sync without duplicate checks
            if Network and Network.peer_id and Network.peer_id() == 1 then
                -- We are host, broadcast our lobby state to all clients
                local lobby_data = {}
                for i, position in ipairs(self.positions) do
                    if position.hero then
                        lobby_data[i] = {
                            peer_id = position.peer_id,
                            user_name = position.user_name,
                            hero_name = position.hero.name,
                            user_id = position.user_id
                        }
                    end
                end
                -- Send to all clients (this will override their local duplicate restrictions)
                for peer_id = 2, 4 do
                    if Network.has_peer and Network.has_peer(peer_id) then
                        Network.send_rpc(peer_id, "doppelgangers_sync_lobby", lobby_data)
                    end
                end
            end
        end
        -- Override assign_any_hero_to to assign the first available hero without checking duplicates
        TeamPreview.assign_any_hero_to = function(self, peer_id, user_name, index)
            local position = self.positions[index]
            position.peer_id = peer_id
            position.user_name = user_name
            self:on_changed()
            local unlocked = {}
            for _, hero_name in ipairs(AvatarSettings.avatars) do
                local hero = self:get_locked_hero_named(hero_name)
                if hero == nil then
                    unlocked[#unlocked + 1] = hero_name
                end
            end
            -- Just assign the first unlocked hero without checking if it's already assigned
            if #unlocked > 0 then
                return self:assign_hero(peer_id, user_name, unlocked[1])
            end
        end
        -- Override assign_any_hero to assign the first available hero without checking duplicates
        TeamPreview.assign_any_hero = function(self, peer_id, user_name)
            local position = self:allocate_position_for(peer_id, user_name)
            if not position then
                return nil
            end
            local unlocked = {}
            for _, hero_name in ipairs(AvatarSettings.avatars) do
                local hero = self:get_locked_hero_named(hero_name)
                if hero == nil then
                    unlocked[#unlocked + 1] = hero_name
                end
            end
            -- Just assign the first unlocked hero without checking if it's already assigned
            if #unlocked > 0 then
                return self:assign_hero(peer_id, user_name, unlocked[1])
            end
        end
        -- Override assign_hero_to_pos to ensure hero assignment is always allowed
        TeamPreview.assign_hero_to_pos = function(self, position, hero_name, signal)
            -- Ensure hero assignment is always allowed
            if position.hero and position.hero.name == hero_name then
                return position.hero
            end
            -- Only remove old hero if it's for the same position (don't affect other players)
            if position.hero then
                position.hero:destroy()
                position.hero = nil
            end
            local selected_loadout = {}
            if position.peer_id == Network.peer_id() then
                local user = ProfileManager:get_user(position.user_name)
                selected_loadout = user:get_loadout_ids_for(hero_name)
                position.user_id = Platform:username(user.user_id)
            end
            local hero_info = {
                on_change = callback(self, "on_changed"),
                world_proxy = self.world_proxy,
                viewport = self.viewport,
                hero_position = position.index,
                spawn_marker_unit = position.spawn_marker,
                hero_name = hero_name,
                selected_loadout = selected_loadout,
                peer_id = position.peer_id,
                user_name = position.user_name,
                user_id = position.user_id,
            }
            -- Always allow assignment without checking for duplicates across other positions
            position.hero = PreviewHero(hero_info)
            if signal ~= false then
                self:on_changed()
            end
            return position.hero
        end
        -- Override assign_hero to prevent interference with existing assignments
        TeamPreview.assign_hero = function(self, peer_id, user_name, hero_name)
            -- print("[" .. MOD_NAME .. "] Client forcing hero assignment: " .. hero_name .. " for peer: " .. peer_id)
            -- Find the position for this peer/user
            local target_position = nil
            for _, position in ipairs(self.positions) do
                if position.peer_id == peer_id and position.user_name == user_name then
                    target_position = position
                    break
                end
            end
            -- If no position found, try to allocate one
            if not target_position then
                target_position = self:allocate_position_for(peer_id, user_name)
            end
            if target_position then
                -- Force assign regardless of server restrictions
                local hero = self:assign_hero_to_pos(target_position, hero_name)
                -- If we're a client, send a network message to force the assignment
                if Network and Network.peer_id and Network.peer_id() ~= 1 and Network.send_rpc then
                    Network.send_rpc(1, "force_hero_assignment", {
                        peer_id = peer_id,
                        user_name = user_name,
                        hero_name = hero_name,
                        position_index = target_position.index
                    })
                    -- print("[" .. MOD_NAME .. "] Sent force assignment to host")
                end
                return hero
            end
            return nil
        end
    end
    return result
end)

