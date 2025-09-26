-- =================================================================================================
-- Author: SavageDuck26, Skapp
-- Version: 2.2
-- Purpose: Main entry point for Doppelgangers mod with toggleable features
-- =================================================================================================


local MOD_NAME = "DoppelgangersMain"

print("[" .. MOD_NAME .. "] Making a few doubles, doubles, doubles, doubles...")

local toggles = {
    lobby_toggle = true,            -- Team preview/lobby duplicate selection
    loadout_toggle = true,          -- Avatar loadout duplicate assignment
    hotjoin_toggle = true,          -- Hotjoin/game client duplicate support
    player_manager_toggle = true,   -- Player manager duplicate support
    network_toggle = true,          -- Network RPC handlers
    server_toggle = true,           -- Game server duplicate support
    revive_toggle = true,           -- revive_toggle functionality
}

local is_host_doppelgangers = false

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)

    if path == "gui/screen_main_menu_ui" and result then
        is_host_doppelgangers = false
        toggles.revive_toggle = false
        toggles.lobby_toggle = false
        toggles.loadout_toggle = false
        toggles.player_manager_toggle = false
        toggles.server_toggle = false
        -- print("[" .. MOD_NAME .. "] NOT HOST")
    end

    if path == "gui/popup_hosting_lobby_ui" and result then
        is_host_doppelgangers = true
        toggles.revive_toggle = true
        toggles.lobby_toggle = true
        toggles.loadout_toggle = true
        toggles.player_manager_toggle = true
        toggles.server_toggle = true
        -- print("[" .. MOD_NAME .. "] IS HOST")
    end

    return result
end)