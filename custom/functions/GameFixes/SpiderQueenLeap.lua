-- =================================================================================================
-- Author: Skapp
-- Purpose: Replaces/patches the spider queen leap logic so completion is position-based
-- =================================================================================================

local MOD_NAME = "GameFixes"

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

log_message("INFO", "Loaded")

local TARGET_SCRIPT_KEY = "characters.spider_queen.spider_queen"

local function has_reached_leap_target(unit, target_position)
	if not target_position then
		return false
	end
	local position = Unit.world_position(unit, 0)
	local dx = position.x - target_position.x
	local dy = position.y - target_position.y
	local dz = position.z - target_position.z
	local dist_sq = dx*dx + dy*dy + dz*dz
	return dist_sq <= 36.0  -- 6 units
end

local function leap_hook(original_func, component, unit, context)
	log_message("INFO", "Leap hook called")
	-- Check if we're on server (where spider AI runs)
	if not (LobbyManager and LobbyManager:is_server()) then
		log_message("INFO", "Not on server, skipping")
		return original_func(component, unit, context)
	end

	local state = context.state
	local ability_state = EntityAux.state_master(unit, "ability")

	if ability_state.is_busy then
		log_message("INFO", "Ability is busy, skipping")
		return
	end

	if not state.target_unit then
		log_message("INFO", "No target unit, skipping")
		return
	end

	local position = Unit.world_position(unit, 0)
	local target_modifiers = {
		max_radius = 15,
		min_radius = 5,
		pass_through_walls = false,
	}
	local target_position = AbilityAux.modify_target_position(component, unit, position, target_modifiers)

	-- Check if we've reached the target (position-based completion)
	if has_reached_leap_target(unit, target_position) then
		log_message("INFO", "Reached leap target, setting done")
		state.leap_attack_done = true
		return
	end

	-- Otherwise, follow the original step-based logic
	log_message("INFO", "Following original logic")
	return original_func(component, unit, context)
end

-- Register callback to run when the game's script chunk for the state is loaded.
Mods.registerFileLoadCallback(TARGET_SCRIPT_KEY, function ()
	log_message("INFO", "CallbackTriggered " .. TARGET_SCRIPT_KEY)

	-- Use Game.update to poll for the function
	if Game and Game.scheduler then
		local polled = false
		Mods.hook:set("FixSpiderQueenLeap_Poll", "Game.update", function(original_func, self, dt)
			if not polled and rawget(_G, "StateSpiderQueen") and _G.StateSpiderQueen.leap_attack_update then
				polled = true
				log_message("INFO", "Polling successful, hooking leap_attack_update")
				Mods.hook:set("FixSpiderQueenLeap", "StateSpiderQueen.leap_attack_update", leap_hook)
				Mods.hook:remove("Game.update", "FixSpiderQueenLeap_Poll")
			end
			return original_func(self, dt)
		end)
	end
end)

-- Also try to hook immediately in case the script has already loaded
-- This handles the case where the mod loads after the target script
if rawget(_G, "StateSpiderQueen") and _G.StateSpiderQueen.leap_attack_update then
	log_message("INFO", "StateSpiderQueen already available, hooking immediately")
	Mods.hook:set("FixSpiderQueenLeap", "StateSpiderQueen.leap_attack_update", leap_hook)
else
	log_message("INFO", "StateSpiderQueen not yet available, relying on callback")
end
