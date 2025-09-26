-- =================================================================================================
-- Author: Skapp
-- Purpose: Ensures the Colosseum button is always visible and correctly positioned in the main menu
--          (including offline) by rebuilding the 'buttons_offline' section and managing its visibility.
--          Also forces valid Colosseum floor ID and dummy info for UI rendering.
-- =================================================================================================

local MOD_NAME = "OfflineColosseum"

-- Initialize logger for this mod
local mod_logger = nil
if Mods and type(Mods) == "table" and Mods.logger and type(Mods.logger) == "table" and Mods.logger.get_logger then
    local success, result = pcall(function()
        return Mods.logger.get_logger(MOD_NAME)
    end)
    if success and result then
        mod_logger = result
    end
end

-- Helper function to log messages (uses the framework logger if available)
local function log_message(level, message)
    if mod_logger then
        mod_logger:log(message, level)
    end
end

-- ------------------------------------------------------------------------------------------------
log_message("INFO", "Loaded")

-- Dummy data for Colosseum to ensure UI always has valid info to display.
local DUMMY_COLOSSEUM_FLOOR_ID = "colosseum_arena_01"
local DUMMY_COLOSSEUM_INFO = {
    environment = "arena",
    spawner_type = "horde",
    name = "The Modded Arena",
    display_name = "The Modded Arena",
}

-- Helper function to create a text shadow prototype for UI elements.
local function create_text_shadow_proto(text, style, size)
    return {
        alpha = 0.5,
        clickable = false,
        color = "black",
        id = "shadow",
        selectable = false,
        text = text,
        style = style,
        position = {
            "left + 2",
            "top + 2",
        },
        size = size,
    }
end

-- Main setup function for the mod, triggered when the target script loads.
local function on_target_manager_loaded()
    log_message("INFO", "CallbackTriggered ScreenMainMenu.rebuild_ui")

    if Mods and Mods.hook then
        local has_finalized_hooks = false
        local deferred_hook_name = MOD_NAME .. "_DeferredHook"

        -- Deferred hook on Game.update to wait for essential global objects to be available.
        Mods.hook:set(deferred_hook_name, "Game.update", function(original_game_update_func, self, dt)
            -- Proceed only when critical UI and game settings tables are initialized.
            if not has_finalized_hooks and
               type(_G.ScreenMainMenu) == "table" and
               type(_G.ColosseumSettings) == "table" and
               type(_G.GUI) == "table"
            then
                has_finalized_hooks = true
                log_message("INFO", "CoreTargetsDetected ScreenMainMenu.rebuild_ui")

                -- Hook ColosseumSettings.get_todays_floor_id to always return a valid dummy ID.
                Mods.hook:set(MOD_NAME, "ColosseumSettings.get_todays_floor_id", function(original_func, self_mgr)
                    local floor_id = original_func(self_mgr)
                    if not floor_id then
                        log_message("INFO", "ColosseumSettings.get_todays_floor_id returned nil. Forcing '" .. DUMMY_COLOSSEUM_FLOOR_ID .. "'.")
                        return DUMMY_COLOSSEUM_FLOOR_ID
                    end
                    return floor_id
                end)

                -- Hook ColosseumSettings.get_colosseum_by_floor_id to return dummy info for our forced ID.
                Mods.hook:set(MOD_NAME, "ColosseumSettings.get_colosseum_by_floor_id", function(original_func, self_mgr, requested_floor_id)
                    if requested_floor_id == DUMMY_COLOSSEUM_FLOOR_ID then
                        log_message("INFO", "ColosseumSettings.get_colosseum_by_floor_id requested forced ID. Returning dummy info.")
                        return DUMMY_COLOSSEUM_INFO
                    end
                    return original_func(self_mgr, requested_floor_id)
                end)

                -- Hook ScreenMainMenu.rebuild_ui to ensure correct button placement.
                Mods.hook:set(MOD_NAME, "ScreenMainMenu.rebuild_ui", function(original_func, self_mgr)
                    log_message("INFO", "CallbackTriggered ScreenMainMenu.rebuild_ui")
                    original_func(self_mgr) -- Let the original function build the UI.

                    -- Safely attempt UI injection and catch any errors.
                    local success, err = pcall(function()
                        local buttons_offline_widget = self_mgr.widget:get("buttons_offline")
                        if buttons_offline_widget then
                            log_message("INFO", "'buttons_offline' widget found. Rebuilding its children.")

                            -- Fallbacks for localization and game type if not yet available.
                            local tr_func = _G.tr or function(key) return key end
                            local game_type_colosseum = _G.GAME_TYPE_COLOSSEUM or "colosseum"

                            local floor_id = _G.ColosseumSettings:get_todays_floor_id()
                            local colosseum_info = _G.ColosseumSettings:get_colosseum_by_floor_id(floor_id)
                            local colosseum_day_text = ""
                            if floor_id and colosseum_info then
                                colosseum_day_text = tr_func("loc_environment_" .. colosseum_info.environment) .. " - " .. tr_func("loc_colosseum_spawner_type") .. tr_func("loc_colosseum_spawner_type_" .. colosseum_info.spawner_type)
                            end

                            -- Define the complete, ordered list of offline button prototypes.
                            local new_offline_button_protos = {
                                {
                                    id = "start_campaign_offline",
                                    style = "title_large",
                                    type = "button",
                                    text = tr_func("loc_menu_main_campaign"),
                                    on = {
                                        selected = function ()
                                            self_mgr:show_tooltip("campaign_offline")
                                            self_mgr.menu_manager.menu_level_daemon:move_to_section("start_game")
                                        end,
                                    },
                                    children = {
                                        create_text_shadow_proto(tr_func("loc_menu_main_campaign"), "title_large_shadow"),
                                    },
                                },
                                {
                                    id = "start_endless_offline",
                                    style = "title_large",
                                    type = "button",
                                    text = tr_func("loc_menu_main_endless"),
                                    on = {
                                        selected = function ()
                                            self_mgr:show_tooltip("endless_offline")
                                        end,
                                    },
                                    children = {
                                        create_text_shadow_proto(tr_func("loc_menu_main_endless"), "title_large_shadow"),
                                    },
                                },
                                {
                                    bg_img = "menu_standard_divider_horizontal_gradient_dark",
                                    size = { 400, 6 },
                                },
                                -- Colosseum button injected here
                                {
                                    id = "start_colosseum_offline",
                                    style = "title_large",
                                    type = "button",
                                    text = tr_func("loc_menu_main_colosseum"),
                                    on = {
                                        selected = function ()
                                            self_mgr:show_tooltip("start_colosseum")
                                            self_mgr.menu_manager.menu_level_daemon:move_to_section("colosseum")
                                        end,
                                        clicked = function()
                                            self_mgr:start_game(game_type_colosseum, false)
                                        end,
                                    },
                                    children = {
                                        {
                                            font_size = 25,
                                            text_align = "left",
                                            text = colosseum_day_text,
                                            position = {
                                                "left",
                                                "bottom + 20",
                                            },
                                        },
                                        create_text_shadow_proto(tr_func("loc_menu_main_colosseum"), "title_large_shadow"),
                                    },
                                },
                                {
                                    type = "spacing",
                                    size = { 0, 25 },
                                },
                                {
                                    bg_img = "menu_standard_divider_horizontal_gradient_dark",
                                    size = { 400, 6 },
                                },
                                -- "BACK" button for offline mode
                                {
                                    id = "return_offline",
                                    style = "title_small",
                                    type = "button",
                                    text = tr_func("loc_menu_back"),
                                    on = {
                                        selected = function ()
                                            self_mgr:show_tooltip("return")
                                        end,
                                        clicked = function ()
                                            self_mgr:transition_to_mode()
                                        end,
                                    },
                                    children = {
                                        create_text_shadow_proto(tr_func("loc_menu_back"), "title_small_shadow"),
                                    },
                                },
                            }

                            -- Overwrite the children of the buttons_offline_widget with our new list.
                            buttons_offline_widget:set_children_from_proto(new_offline_button_protos)
                            log_message("INFO", "Re-populated 'buttons_offline' with new protos including Colosseum.")

                            GUI:finalize_layout() -- Trigger global UI layout update.
                        else
                            log_message("INFO", "'buttons_offline' widget not found. Cannot add Colosseum button.")
                        end
                    end)
                    if not success then
                        log_message("ERROR", "UI Injection failed: " .. tostring(err))
                    end
                end)

                -- Hook ScreenMainMenu.on_enter to manage visibility of button containers based on menu state.
                Mods.hook:set(MOD_NAME, "ScreenMainMenu.on_enter", function(original_func, self_mgr, ...)
                    local result = original_func(self_mgr, ...)
                    log_message("INFO", string.format("ScreenMainMenu.on_enter called. Current menu_state: %s", tostring(self_mgr.menu_state)))

                    -- Set visibility for offline buttons.
                    local buttons_offline_widget = self_mgr.widget:get("buttons_offline")
                    if buttons_offline_widget then
                        buttons_offline_widget:set_visible(self_mgr.menu_state == "offline")
                        log_message("INFO", string.format("'buttons_offline' widget set to %s on '%s' state.", tostring(buttons_offline_widget.visible), tostring(self_mgr.menu_state)))
                    end

                    -- Set visibility for online buttons.
                    local buttons_online_widget = self_mgr.widget:get("buttons_online")
                    if buttons_online_widget then
                        buttons_online_widget:set_visible(self_mgr.menu_state == "online")
                    end

                    -- Set visibility for quick join buttons.
                    local buttons_quick_join_widget = self_mgr.widget:get("buttons_quick_join")
                    if buttons_quick_join_widget then
                        buttons_quick_join_widget:set_visible(self_mgr.menu_state == "quick_join")
                    end

                    -- Set visibility for top-level buttons.
                    local buttons_top_level_widget = self_mgr.widget:get("buttons")
                    if buttons_top_level_widget then
                        buttons_top_level_widget:set_visible(self_mgr.menu_state == "top")
                    end

                    GUI:finalize_layout() -- Final global layout update.

                    return result
                end)

                -- Hook ScreenMainMenu.update for general observations (original function handles rebuild_ui calls).
                Mods.hook:set(MOD_NAME, "ScreenMainMenu.update", function(original_func, self_mgr, dt)
                    return original_func(self_mgr, dt)
                end)

                -- Clean up the temporary deferred hook.
                log_message("INFO", "TemporaryHookRemoved Game.update " .. deferred_hook_name)
                Mods.hook:remove("Game.update", deferred_hook_name)
            end

            return original_game_update_func(self, dt)
        end)
    else
        log_message("ERROR", "Mods.hook system not available.")
    end
end

-- Register the setup function to be called when the target script loads.
local TARGET_SCRIPT_KEY = "lua.menu.screen_main_menu"
Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, on_target_manager_loaded)
