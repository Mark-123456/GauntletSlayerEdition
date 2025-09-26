-- =================================================================================================
-- Author: Skapp
-- Purpose: Performs a one-time automatic floor jump when entering the teleporter in Endless mode,
--          advancing the player by a configurable number of floors while ensuring
--          the floor index does not exceed a specified maximum cap.
-- =================================================================================================

local MOD_NAME = "EndlessFirstTeleport"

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

-- Helper function to log messages (uses the framework logger)
local function log_message(level, message)
    if mod_logger then
        mod_logger:log(message, level)
    end
end

-- ------------------------------------------------------------------------------------------------
log_message("INFO", "Loaded")

local TARGET_SCRIPT_KEY = "lua.managers.endless_server"
local FIRST_JUMP_STEP   = 10
local FLOOR_CAP         = 8192
local ENABLE_FIRST_JUMP = true

-- ---------------------------------------------------------------
-- All real work in a *setup* function we can call later
-- ---------------------------------------------------------------
local function setup()

    Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, function ()
        log_message("INFO", "CallbackTriggered " .. TARGET_SCRIPT_KEY)

        -- Deferred one‑time hook: wait for EndlessServer to exist
        local wait_hook = MOD_NAME .. "_wait"
        Mods.hook:set(wait_hook, "Game.update", function(orig, game, dt)
            if type(_G.EndlessServer) ~= "table" then
                return orig(game, dt)
            end

            -- Install the real change_dungeon hook
            Mods.hook:remove("Game.update", wait_hook)

            Mods.hook:set(MOD_NAME, "EndlessServer.change_dungeon",
                function(orig_change, self, seed, floor_id)

                    if not ENABLE_FIRST_JUMP or self._fj_first_jump_used or self._floor_index ~= 1 then
                        return orig_change(self, seed, floor_id)
                    end

                    if self._game_server.last_exit_next_floor == "teleport" then
                        self._fj_first_jump_used = true

                        -- Manual + jump with floor index adjusted by -1 and capped at FLOOR_CAP
                        local new_floor = self._floor_index + FIRST_JUMP_STEP - 1
                        if new_floor > FLOOR_CAP then
                            new_floor = FLOOR_CAP
                        end

                        self:set_floor_index(new_floor)
                        self._game_server.last_exit_next_floor = nil

                        ProceduralSpawningManager:set_encounter_credits_multiplier(
                            1 + (new_floor - 1) * 2 / 10)

                        self._network_router:transmit_to_all(
                            "rpc_endless_set_floor_index",
                            self._previous_floor_index,
                            self._floor_index,
                            self._endless_progression.best_floor_index)

                        local level = EndlessServer.get_floor(self._floor_index)

                        log_message("INFO", "Mega jump! New floor: %d (+%d)", new_floor, FIRST_JUMP_STEP)

                        return nil, level.floor_id
                    end

                    return orig_change(self, seed, floor_id)
                end)

            log_message("INFO", "Hooked EndlessServer.change_dungeon")
            return orig(game, dt)
        end)
    end)
end

-- ----------------------------------------------------------------
-- If Mods.hook exists *now*, run setup immediately (stage 2);
-- otherwise return it so the bootstrap will call it later.
-- ----------------------------------------------------------------
if Mods and Mods.hook then
    setup()
else
    return setup
end