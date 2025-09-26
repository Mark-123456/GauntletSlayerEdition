-- =================================================================================================
-- Author: SavageDuck26, Skapp
-- Purpose: Network RPC handlers for Doppelgangers mod
-- =================================================================================================

local MOD_NAME = "DoppelNetwork"

-- Register network RPC for lobby synchronization
if Network and Network.register_rpc then
    Network.register_rpc("doppelgangers_sync_lobby", function(sender_peer_id, lobby_data)
        print("[" .. MOD_NAME .. "] Received lobby sync from host")
        
        -- Find the team preview instance and update it
        if TeamPreview and _G.team_preview_instance then
            local team_preview = _G.team_preview_instance
            for i, position_data in pairs(lobby_data) do
                local position = team_preview.positions[i]
                if position and position_data then
                    -- Force assign the hero without any duplicate checks
                    team_preview:assign_hero_to_pos(position, position_data.hero_name, false)
                end
            end
        end
    end)
    
    Network.register_rpc("force_hero_assignment", function(sender_peer_id, assignment_data)
        -- print("[" .. MOD_NAME .. "] Host received force assignment request: " .. assignment_data.hero_name)
        
        -- Force assign the hero on the host side (bypass all restrictions)
        if TeamPreview and _G.team_preview_instance then
            local team_preview = _G.team_preview_instance
            local position = team_preview.positions[assignment_data.position_index]
            if position then
                team_preview:assign_hero_to_pos(position, assignment_data.hero_name, false)
                -- print("[" .. MOD_NAME .. "] Host forced assignment of " .. assignment_data.hero_name)
            end
        end
    end)
    
    Network.register_rpc("force_hotjoin_assignment", function(sender_peer_id, assignment_data)
        -- print("[" .. MOD_NAME .. "] Host received force hotjoin request: " .. assignment_data.avatar_type)
        local ok, err = pcall(function()
            -- Validate player_go_id to prevent crashes
            if not assignment_data.player_go_id or assignment_data.player_go_id == 0 then
                -- print("[" .. MOD_NAME .. "] Invalid player_go_id, attempting to find by controller")
                -- Try to find player by controller name instead
                if assignment_data.controller_name and PlayerManager then
                    local player_info = PlayerManager:get_player_info_by_controller_name(assignment_data.controller_name)
                    if player_info then
                        assignment_data.player_go_id = player_info.go_id
                    end
                end
                if not assignment_data.player_go_id or assignment_data.player_go_id == 0 then
                    -- print("[" .. MOD_NAME .. "] Could not resolve player_go_id, aborting")
                    return
                end
            end
            
            -- Force accept the hotjoin request on server side
            if PartyLeadManager and PartyLeadManager.assign_player_type then
                PartyLeadManager:assign_player_type(assignment_data.player_go_id, assignment_data.avatar_type)
                -- print("[" .. MOD_NAME .. "] Host forced hotjoin assignment of " .. assignment_data.avatar_type)
            end
            -- Also force it in PlayerManager if available
            if PlayerManager and PlayerManager.get_player_info then
                local player_info = PlayerManager:get_player_info(assignment_data.player_go_id)
                if player_info then
                    player_info.avatar_type = assignment_data.avatar_type
                    player_info.loadout_ids = assignment_data.loadout_ids
                    -- Ensure username is properly set for all players
                    if assignment_data.user_name and not player_info.name then
                        player_info.name = assignment_data.user_name
                        PlayerManager:set_local_player_name(assignment_data.player_go_id, assignment_data.user_name)
                    end
                    -- print("[" .. MOD_NAME .. "] Updated player info for hotjoin")
                end
            end
        end)
        if not ok then
            -- print("[" .. MOD_NAME .. "] Error in force_hotjoin_assignment: " .. tostring(err))
        end
    end)
    
    Network.register_rpc("sync_player_data", function(sender_peer_id, player_data)
        -- print("[" .. MOD_NAME .. "] Syncing player data from peer " .. sender_peer_id)
        local ok, err = pcall(function()
            if PlayerManager and PlayerManager.get_player_info and player_data.player_go_id then
                local player_info = PlayerManager:get_player_info(player_data.player_go_id)
                if player_info then
                    if player_data.user_name and player_data.user_name ~= "" then
                        player_info.name = player_data.user_name
                        player_info.user_name = player_data.user_name
                    end
                    if player_data.controller_name then
                        player_info.controller_name = player_data.controller_name
                    end
                    if player_data.avatar_type then
                        player_info.avatar_type = player_data.avatar_type
                    end
                    -- print("[" .. MOD_NAME .. "] Synced player data for " .. (player_data.user_name or "unknown"))
                end
            end
        end)
        if not ok then
            -- print("[" .. MOD_NAME .. "] Error in sync_player_data: " .. tostring(err))
        end
    end)
    
    -- Register network RPC for revive requests (using correct RPC name from network_messages.lua)
    Network.register_rpc("rpc_revive_request", function(sender_peer_id, player_go_id)
        -- print("[" .. MOD_NAME .. "] Received revive request RPC from peer " .. sender_peer_id .. " for player " .. player_go_id)
        -- This will be handled by GameServer when the server hooks are loaded
    end)
end

