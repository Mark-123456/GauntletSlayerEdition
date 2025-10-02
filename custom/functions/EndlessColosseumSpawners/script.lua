-- =================================================================================================
-- Author: Skapp
-- Credits: Hoyt for the original (birdmod)
-- Version: 1.0.0
-- Purpose: Replaces endless mode spawners with Colosseum towers that alternate between 
--          hazard abilities and environment-appropriate monster spawning
-- =================================================================================================

local MOD_NAME = "EndlessColosseumSpawners"
local Logger = _G.Logger
Logger.std(MOD_NAME, "Loaded")
local TARGET_SCRIPT_KEY = "lua.managers.procedural_spawning_manager"

-- =================================================================================================
-- GLOBAL STATE AND CORE FUNCTIONS
-- =================================================================================================

-- Passive tracking system state
local natural_ability_counts = {} -- Track natural ability usage counts per spawner
local spawner_abilities = {} -- Track which ability each spawner uses
local monster_spawn_threshold = 2 -- Number of natural ability uses before triggering monster spawn

-- Difficulty config: set to "low", "medium", or "high". Adjust this at the top of the file.
local DIFFICULTY = "low" -- "low", "medium", "high"

-- Dice and probability settings per difficulty (DnD-style die)
local DIFFICULTY_DICE = {
	low =    { sides = 6,  replace_chance = 0.25 }, -- lower chance to become colosseum; spawn less frequently
	medium = { sides = 8,  replace_chance = 0.5  }, -- balanced
	high =   { sides = 12, replace_chance = 0.8  }, -- high chance to become colosseum; spawn more often
}

-- Per-spawner spawn thresholds (unit_id -> threshold)
local spawner_spawn_thresholds = {}

-- Counters for spawn distribution analysis (reset on new encounter)
local TOTAL_SPAWNERS_CREATED = 0
local SPAWNER_TYPE_COUNTS = {}

local function reset_spawner_counters()
	TOTAL_SPAWNERS_CREATED = 0
	SPAWNER_TYPE_COUNTS = {}
end

local function summarize_spawner_counters()
	print("[" .. MOD_NAME .. "] Spawner distribution summary: total=" .. tostring(TOTAL_SPAWNERS_CREATED))
	local printed = 0
	for path, count in pairs(SPAWNER_TYPE_COUNTS) do
		print("[" .. MOD_NAME .. "]   " .. tostring(path) .. " = " .. tostring(count))
		printed = printed + 1
		if printed >= 50 then break end
	end
end

local function roll_die(sides)
	return math.random(1, sides)
end

-- Determine spawn threshold (how many ability uses before spawning a monster) from a die roll
local function determine_spawn_threshold_from_roll(roll, sides)
	local p = roll / sides
	-- p closer to 1 => more frequent spawns (lower threshold)
	if p >= 0.95 then
		return 1
	elseif p >= 0.75 then
		return 1
	elseif p >= 0.6 then
		return 2
	elseif p >= 0.4 then
		return 3
	else
		-- Lowest outcomes result in rarer spawns (4-6 uses)
		return math.random(4, 6)
	end
end

-- Function to handle natural ability usage (called by the hook)
local function handle_natural_ability_usage(unit, ability_name)
	local unit_id = tostring(unit)
	
	-- Auto-setup tracking if not already tracked but this is a known colosseum ability
	if not natural_ability_counts[unit_id] or not spawner_abilities[unit_id] then
		-- Check if this is a known colosseum spawner ability
		local is_colosseum_ability = false
		for spawner_name, config in pairs(colosseum_spawner_configs) do
			if config.ability_name == ability_name then
				is_colosseum_ability = true
				break
			end
		end
		
		-- If it's a colosseum ability, auto-setup tracking
		if is_colosseum_ability then
			Logger.std(MOD_NAME, "CallbackTriggered")
			Logger.std(MOD_NAME, "Info", "Auto-setting up tracking for %s spawner", ability_name)
			natural_ability_counts[unit_id] = 0
			spawner_abilities[unit_id] = ability_name
		else
			-- Not a tracked spawner, ignore
			return
		end
	end
	
	-- Increment the count for this spawner
	natural_ability_counts[unit_id] = natural_ability_counts[unit_id] + 1
	
	   Logger.std(MOD_NAME, "Info", "%s used (%d/%d)", spawner_abilities[unit_id], natural_ability_counts[unit_id], monster_spawn_threshold)
	
	 -- Check if we've reached the per-spawner threshold to spawn monsters
	 local threshold = spawner_spawn_thresholds[unit_id] or monster_spawn_threshold
	 if natural_ability_counts[unit_id] >= threshold then
		 Logger.std(MOD_NAME, "Info", "Spawning monsters after %d ability uses (threshold %d)", natural_ability_counts[unit_id], threshold)
		
		-- Reset the counter
		natural_ability_counts[unit_id] = 0
		
		-- Spawn monsters using the proven working approach from old files
		Logger.std(MOD_NAME, "Info", "Getting environment monster spawners...")
		
		-- Use the EXACT working environment detection from old files
		local env_name = nil
		if DungeonManager and DungeonManager.get_current_environment_name then
			env_name = DungeonManager:get_current_environment_name()
		end
		
		Logger.std(MOD_NAME, "Info", "Environment detection - Name: %s", tostring(env_name))
		
		-- Use simple direct spawner selection (matching old file pattern)
		local monster_spawners = {
			"gameobjects/spawners/spawner_crypt_skeleton",
			"gameobjects/spawners/spawner_caves_orc",
			"gameobjects/spawners/spawner_lava_cultist"
		}
		
		-- Apply environment-specific spawners (from old file logic)
		if env_name == "d01_crypt" then
			monster_spawners = {
				"gameobjects/spawners/spawner_crypt_skeleton",
				"gameobjects/spawners/spawner_crypt_mummy",
				"gameobjects/spawners/spawner_ghost"
			}
		elseif env_name == "d01_caves" then
			monster_spawners = {
				"gameobjects/spawners/spawner_caves_grunt",
				"gameobjects/spawners/spawner_caves_orc"
			}
		elseif env_name == "d01_lava" then
			monster_spawners = {
				"gameobjects/spawners/spawner_lava_cultist",
				"gameobjects/spawners/spawner_lava_daemon"
			}
		end
		
		local random_spawner = monster_spawners[math.random(#monster_spawners)]
		Logger.std(MOD_NAME, "Info", "Selected random spawner: %s", tostring(random_spawner))
		
		-- Use EXACT working position pattern from old files
		local unit_position = Unit.world_position(unit, 0)
		Logger.std(MOD_NAME, "Info", "Unit position: %s", tostring(unit_position))
		
		-- Use EXACT working spawning pattern from old files
		Logger.std(MOD_NAME, "Info", "Attempting to spawn entity...")
		local success, spawned_entity = pcall(function()
			return FlowCallbacks.state_game.entity_spawner:spawn_entity(random_spawner, unit_position, Quaternion.identity(), nil, {spawn_info_key = "generator"})
		end)
		
		Logger.std(MOD_NAME, "Info", "Spawn attempt - Success: %s", tostring(success))
		if success then
			Logger.std(MOD_NAME, "Info", "Spawned entity: %s", tostring(spawned_entity))
		else
			Logger.std(MOD_NAME, "Error", tostring(spawned_entity))
		end
		
		-- Use EXACT working cleanup pattern from old files
		if success and spawned_entity then
			Logger.std(MOD_NAME, "Info", "SUCCESS: Monster spawner created from natural ability usage")
			
			-- Make invisible and disable collision (exact pattern from old files)
			pcall(function() 
				Unit.set_unit_visibility(spawned_entity, false) 
			end)
			pcall(function()
				-- Disable collision for the spawned monster spawner
				if Unit.has_data(spawned_entity, "collision_filter") then
					Unit.set_data(spawned_entity, "collision_filter", "no_collision")
				end
				-- Alternative collision disabling methods
				if PhysicsWorld and Unit.world(spawned_entity, "physics") then
					local physics_world = Unit.world(spawned_entity, "physics")
					local actors = Unit.actors(spawned_entity, "physics")
					for i = 1, #actors do
						PhysicsWorld.set_collision_filter(physics_world, actors[i], "no_collision")
					end
				end
			end)
			
			-- Schedule cleanup using direct API (like old files)
			Game.scheduler:delay_action(3, function()
				pcall(function()
					if EntityAux.is_alive_entity(spawned_entity) then
						FlowCallbacks.state_game.entity_spawner:despawn_entity(spawned_entity, false)
					end
				end)
			end)
		else
			Logger.std(MOD_NAME, "Error", "Failed to spawn monster spawner")
		end
	end
end

-- =================================================================================================
-- COLOSSEUM SPAWNER LOGIC
-- =================================================================================================

-- Auto-populate available Colosseum spawner replacements
local function get_colosseum_spawner_types()
	return {
		"gameobjects/spawners/spawner_beam",
		"gameobjects/spawners/spawner_exploding", 
		"gameobjects/spawners/spawner_exploding", 
		"gameobjects/spawners/spawner_freeze_nova",
		"gameobjects/spawners/spawner_freeze_nova",
		"gameobjects/spawners/spawner_mortar",
		"gameobjects/spawners/spawner_mortar",
		-- "gameobjects/spawners/spawner_poison_launcher",   -- Disabled due to bugs
		"gameobjects/spawners/spawner_twister"
	}
end

-- Cached spawner types for performance
local COLOSSEUM_SPAWNER_TYPES = get_colosseum_spawner_types()

-- Endless spawners that should be replaced (randomized selection)
local ENDLESS_SPAWNERS_TO_REPLACE = {
	["spawner_caves_grunt"] = true,
	["spawner_caves_grunt_t1"] = true,
	["spawner_caves_orc"] = true,
	["spawner_crypt_mummy"] = false,
	["spawner_crypt_mummy_t1"] = true,
	["spawner_crypt_skeleton"] = true,
	["spawner_crypt_skeleton_t1"] = true,
	["spawner_lava_cultist"] = true,
	["spawner_lava_cultist_t1"] = true,
	["spawner_lava_daemon"] = true,
	["spawner_lava_daemon_t1"] = true,
	["spawner_ghost"] = true
}

-- Spawners that should NOT be replaced (special, invisible, unit-based)
local PROTECTED_SPAWNERS = {
	["spawner_invisible"] = true,
	["spawner_force_field"] = true,
	["spawner_selfdestruct"] = true,
	["spawner_teleport"] = true,
	["spawner_trap"] = true,
	["spawner_tutorial"] = true,
	["goldspawner"] = true
}


-- Function to replace endless spawners with random colosseum spawners
local function replace_spawner_path(unit_path)
	-- Extract just the spawner name for checking
	local spawner_name = string.match(unit_path, "([^/]+)$")
	
	-- Don't replace protected spawners
	if spawner_name and PROTECTED_SPAWNERS[spawner_name] then
		return unit_path
	end
	
	-- Don't replace swamp spawners (they have nested paths)
	if string.find(unit_path, "swamp") then
		return unit_path
	end
	
	-- Check if this endless spawner should be replaced
	if spawner_name and ENDLESS_SPAWNERS_TO_REPLACE[spawner_name] then
		-- Use difficulty to decide whether this spawner becomes a Colosseum spawner
		local dice = DIFFICULTY_DICE[DIFFICULTY] or DIFFICULTY_DICE.medium
	print("[" .. MOD_NAME .. "] ROLL (replace chance) for " .. tostring(spawner_name) .. ": 1d" .. tostring(dice.sides))
	local roll = roll_die(dice.sides)
	local become_colosseum = (roll / dice.sides) <= dice.replace_chance
	print("[" .. MOD_NAME .. "] ROLL RESULT: " .. tostring(roll) .. " (1/" .. tostring(dice.sides) .. ") => become_colosseum=" .. tostring(become_colosseum))

		if become_colosseum then
			-- Randomly select a Colosseum spawner for maximum variety
			local random_index = math.random(#COLOSSEUM_SPAWNER_TYPES)
			local replacement = COLOSSEUM_SPAWNER_TYPES[random_index]
			local replacement_name = string.match(replacement, "([^/]+)$")

			print("[" .. MOD_NAME .. "] REPLACE (roll=" .. roll .. "/" .. dice.sides .. "): " .. spawner_name .. " -> " .. replacement_name)

			-- If we assign a replacement, precompute a spawn threshold for this replacement pattern
			-- so later, when the unit is detected and tracked, we can set a per-spawner threshold.
			-- Store thresholds by replacement path as a fallback default
			if not spawner_spawn_thresholds[replacement] then
				spawner_spawn_thresholds[replacement] = determine_spawn_threshold_from_roll(roll, dice.sides)
			end

			return replacement
		else
			-- Did not become a Colosseum spawner
			print("[" .. MOD_NAME .. "] KEEP original (roll=" .. roll .. "/" .. dice.sides .. "): " .. tostring(spawner_name))
			return unit_path
		end
	end
	
	return unit_path
end

-- Setup passive tracking for Colosseum spawners
local function setup_colosseum_passive_tracking(unit, ability_name)
	local unit_id = tostring(unit)
	
	-- Initialize tracking for this spawner
	natural_ability_counts[unit_id] = 0
	spawner_abilities[unit_id] = ability_name
	-- Determine per-spawner threshold: prefer any precomputed threshold stored for this replacement path
	local dice = DIFFICULTY_DICE[DIFFICULTY] or DIFFICULTY_DICE.medium
	local sides = dice.sides
	local default_threshold = monster_spawn_threshold

	-- Try to compute a threshold based on ability_name mapping. This is best-effort: we map ability->replacement path
	-- by scanning known COLOSSEUM_SPAWNER_TYPES to find a matching name.
	local replacement_key = nil
	for _, path in ipairs(COLOSSEUM_SPAWNER_TYPES) do
		if string.match(path, "([^/]+)$") == ability_name or string.match(path, "([^/]+)$") == ability_name .. "_spawner" then
			replacement_key = path
			break
		end
	end

	local threshold = nil
	if replacement_key and spawner_spawn_thresholds[replacement_key] then
		threshold = spawner_spawn_thresholds[replacement_key]
		else
			-- Roll a die to determine threshold for this particular spawner
			print("[" .. MOD_NAME .. "] ROLL (threshold) for new tracker: 1d" .. tostring(sides))
			local roll = roll_die(sides)
			threshold = determine_spawn_threshold_from_roll(roll, sides)
			print("[" .. MOD_NAME .. "] ROLL RESULT (threshold): " .. tostring(roll) .. " => threshold=" .. tostring(threshold))
	end

	spawner_spawn_thresholds[unit_id] = threshold

	Logger.std(MOD_NAME, "Info", "Tracking %s spawner (threshold: %d)", ability_name, threshold)
end

-- =================================================================================================
-- COLOSSEUM SPAWNER DEFINITIONS
-- =================================================================================================

-- Colosseum spawner configurations with alternation logic
local colosseum_spawner_configs = {
	["spawner_beam"] = {
		ability_name = "beam"
	},
	["spawner_exploding"] = {
		ability_name = "effects"
		--ability_name = "reactive_explosion"
	},
	["spawner_freeze_nova"] = {
		ability_name = "freeze_nova"
	},
	["spawner_mortar"] = {
		ability_name = "mortar_mine"
	},
	["spawner_poison_launcher"] = {
		ability_name = "gas_projectile"
	},
	["spawner_twister"] = {
		ability_name = "summon_twister"
	}
}

-- =================================================================================================
-- HOOK SETUP
-- =================================================================================================

local function on_procedural_spawning_manager_loaded()
   Logger.std(MOD_NAME, "Hooking", "ProceduralSpawningManager.select_groups")

	if Mods and Mods.hook then
		local has_finalized_hooks = false
		local deferred_hook_name = MOD_NAME .. "_DeferredHook"

		Mods.hook:set(deferred_hook_name, "Game.update", function(original_game_update_func, self, dt)
			if not has_finalized_hooks and type(_G.ProceduralSpawningManager) == "table" then
				has_finalized_hooks = true
   				Logger.std(MOD_NAME, "WaitingFor", "ProceduralSpawningManager.select_groups")

				-- Hook 1: Replace endless spawners with Colosseum spawners
				Mods.hook:set(MOD_NAME .. "_SpawnerReplacement", "ProceduralSpawningManager.select_groups", function(original_func, self_mgr, node, credits, is_encounter)
					local success_hook, result = pcall(function()
						-- Call original function to get the groups
						local groups = original_func(self_mgr, node, credits, is_encounter)
						
						-- Replace spawner paths in ALL groups (not just endless mode)
						-- This matches the working full-file version behavior
						if groups then
							local replacements_made = 0
							for i, group in ipairs(groups) do
								if group.is_spawner and group.enemy_infos then
									-- Collect all spawners and their replacements first
									local spawner_replacements = {}
									
									for _, enemy_info in ipairs(group.enemy_infos) do
										local original_path = enemy_info.unit_path
										local replacement_path = replace_spawner_path(original_path)
										
										if replacement_path ~= original_path then
											replacements_made = replacements_made + 1
											
											-- Group by replacement path to avoid duplicates
											if not spawner_replacements[replacement_path] then
												spawner_replacements[replacement_path] = 0
											end
											spawner_replacements[replacement_path] = spawner_replacements[replacement_path] + 1
										end
									end
									
									-- If we made replacements, rebuild the group
									if next(spawner_replacements) then
										-- Clear the original enemy_infos
										group.enemy_infos = {}
										
										-- Create one enemy_info per unique replacement
										for replacement_path, count in pairs(spawner_replacements) do
											table.insert(group.enemy_infos, {
												unit_path = replacement_path,
												max = {1, 1, 1, 1}, -- LINEAR_AMOUNT_ONE equivalent
											})
											-- Bookkeeping for distribution analysis
											TOTAL_SPAWNERS_CREATED = TOTAL_SPAWNERS_CREATED + 1
											SPAWNER_TYPE_COUNTS[replacement_path] = (SPAWNER_TYPE_COUNTS[replacement_path] or 0) + 1
										end
									end
								end
							end
							
							if replacements_made > 0 then
								print("[" .. MOD_NAME .. "] REPLACEMENTS MADE: " .. replacements_made .. " spawners replaced")
								-- Print a quick distribution summary for visibility
								summarize_spawner_counters()
							end
						end
						
						return groups
					end)
					
					if not success_hook then
						print("[" .. MOD_NAME .. "] ERROR in select_groups hook: " .. tostring(result))
						-- Return original function result as fallback
						return original_func(self_mgr, node, credits, is_encounter)
					end
					
					return result
				end)

				-- Hook 2: Clear tracking state on new encounters
				Mods.hook:set(MOD_NAME .. "_ClearCaches", "ProceduralSpawningManager.clear", function(original_func, self_mgr)
					local success_hook, result = pcall(function()
						-- Clear tracking state for new encounters
						natural_ability_counts = {}
						spawner_abilities = {}

						-- Reset distribution counters
						reset_spawner_counters()
						
						print("[" .. MOD_NAME .. "] Cleared tracking state for new encounter")
						
						return original_func(self_mgr)
					end)
					
					if not success_hook then
						print("[" .. MOD_NAME .. "] ERROR in clear hook: " .. tostring(result))
						return original_func(self_mgr)
					end
					
					return result
				end)

				-- Hook 3: Detect and track Colosseum spawners
				local spawner_check_interval = 0
				local known_spawners = {}
				local debug_check_count = 0
				local max_spawners_per_room = 10 -- Limit spawners to prevent excessive processing
				
				Mods.hook:set(MOD_NAME .. "_SpawnerCheck", "Game.update", function(original_func, self, dt)
					-- Call original first
					local result = original_func(self, dt)
						
						-- Check for new spawners every 2 seconds
						spawner_check_interval = spawner_check_interval + dt
						if spawner_check_interval > 2.0 then
							spawner_check_interval = 0
							debug_check_count = debug_check_count + 1
							
							pcall(function()
								-- Debug: Check if AIManager exists and has monsters
								if debug_check_count <= 3 then -- Only log first few checks
									if not _G.AIManager then
										print("[" .. MOD_NAME .. "] DEBUG: AIManager not found")
									elseif not _G.AIManager.monsters then
										print("[" .. MOD_NAME .. "] DEBUG: AIManager.monsters not found")
									else
										local monster_count = 0
										for unit, _ in pairs(_G.AIManager:monsters()) do
											monster_count = monster_count + 1
										end
										print("[" .. MOD_NAME .. "] DEBUG: Found " .. monster_count .. " monsters in AIManager")
									end
								end
								
								-- Try multiple approaches to find spawners
								local spawners_found = 0
								local total_known_spawners = 0
								for _ in pairs(known_spawners) do
									total_known_spawners = total_known_spawners + 1
								end
								
								-- Don't process more spawners if we already have too many
								if total_known_spawners >= max_spawners_per_room then
									return
								end
								
								-- Approach 1: Check AIManager monsters
								if _G.AIManager and _G.AIManager.monsters then
									for unit, _ in pairs(_G.AIManager:monsters()) do
										if not known_spawners[unit] and _G.Unit and _G.Unit.alive and _G.Unit.alive(unit) then
											local success_check, spawner_name = pcall(function()
												local unit_data = _G.Unit.get_data(unit, "unit_path")
												if unit_data then
													return string.match(unit_data, "([^/]+)$")
												end
												return nil
											end)
											
											if success_check and spawner_name and colosseum_spawner_configs[spawner_name] then
												known_spawners[unit] = true
												spawners_found = spawners_found + 1
												print("[" .. MOD_NAME .. "] Found Colosseum spawner via AIManager: " .. spawner_name)
												
												local config = colosseum_spawner_configs[spawner_name]
												-- Add small delay to prevent conflicts
												if _G.Game and _G.Game.scheduler then
													_G.Game.scheduler:delay_action(0.1, function()
														setup_colosseum_passive_tracking(unit, config.ability_name)
													end)
												else
													print("[" .. MOD_NAME .. "] Skipping passive tracking setup - scheduler not available")
												end
											end
										end
									end
								end
								
								-- Approach 2: Try DungeonManager if available
								if spawners_found == 0 and _G.DungeonManager and _G.DungeonManager.unit_to_nodes then
									for unit, _ in pairs(_G.DungeonManager.unit_to_nodes) do
										if not known_spawners[unit] and _G.Unit and _G.Unit.alive and _G.Unit.alive(unit) then
											local success_check, spawner_name = pcall(function()
												local unit_data = _G.Unit.get_data(unit, "unit_path")
												if unit_data then
													return string.match(unit_data, "([^/]+)$")
												end
												return nil
											end)
											
											if success_check and spawner_name and colosseum_spawner_configs[spawner_name] then
												known_spawners[unit] = true
												spawners_found = spawners_found + 1
												print("[" .. MOD_NAME .. "] Found Colosseum spawner via DungeonManager: " .. spawner_name)
												
												local config = colosseum_spawner_configs[spawner_name]
												-- Add small delay to prevent conflicts
												if _G.Game and _G.Game.scheduler then
													_G.Game.scheduler:delay_action(0.1, function()
														setup_colosseum_passive_tracking(unit, config.ability_name)
													end)
												else
													print("[" .. MOD_NAME .. "] Skipping passive tracking setup - scheduler not available")
												end
											end
										end
									end
								end
								
								-- Approach 3: Try FlowCallbacks.state_game.entity_spawner if available
								if spawners_found == 0 and _G.FlowCallbacks and _G.FlowCallbacks.state_game and _G.FlowCallbacks.state_game.entity_spawner then
									local entity_spawner = _G.FlowCallbacks.state_game.entity_spawner
									if entity_spawner._entities then
										for unit, _ in pairs(entity_spawner._entities) do
											if not known_spawners[unit] and _G.Unit and _G.Unit.alive and _G.Unit.alive(unit) then
												local success_check, spawner_name = pcall(function()
													local unit_data = _G.Unit.get_data(unit, "unit_path")
													if unit_data then
														return string.match(unit_data, "([^/]+)$")
													end
													return nil
												end)
												
												if success_check and spawner_name and colosseum_spawner_configs[spawner_name] then
													known_spawners[unit] = true
													spawners_found = spawners_found + 1
													print("[" .. MOD_NAME .. "] Found Colosseum spawner via EntitySpawner: " .. spawner_name)
													
													local config = colosseum_spawner_configs[spawner_name]
													-- Add small delay to prevent conflicts
													if _G.Game and _G.Game.scheduler then
														_G.Game.scheduler:delay_action(0.1, function()
															setup_colosseum_passive_tracking(unit, config.ability_name)
														end)
													else
														print("[" .. MOD_NAME .. "] Skipping passive tracking setup - scheduler not available")
													end
												end
											end
										end
									end
								end
								
								if debug_check_count <= 3 and spawners_found == 0 then
									print("[" .. MOD_NAME .. "] DEBUG: No Colosseum spawners found in check " .. debug_check_count)
								end
							end)
						end
						
						return result
					end)

				-- Hook 4: Detect natural ability usage for alternation logic
				local function try_ability_hook()
					local success_ability = pcall(function()
						if _G.EntityAux and _G.EntityAux.queue_command_master then
							local original_queue_command = _G.EntityAux.queue_command_master
							
							_G.EntityAux.queue_command_master = function(unit, component_name, command_name, command_data)
								local result = original_queue_command(unit, component_name, command_name, command_data)
								
								-- Check if this is an ability command from a tracked spawner
								if component_name == "ability" and command_name == "execute_ability" and command_data and command_data.ability_name then
									pcall(function()
										if _G.Unit and _G.Unit.alive and _G.Unit.alive(unit) then
											local unit_id = tostring(unit)
											
											if spawner_abilities[unit_id] and spawner_abilities[unit_id] == command_data.ability_name then
												handle_natural_ability_usage(unit, command_data.ability_name)
											end
										end
									end)
								end
								
								return result
							end
							
							return true
						end
						return false
					end)
					
					if success_ability then
						print("[" .. MOD_NAME .. "] Natural ability detection hooked!")
					else
						print("[" .. MOD_NAME .. "] Trying alternative ability detection methods")
						
						-- Try alternative hook via AbilityComponent
						pcall(function()
							if _G.AbilityComponent and _G.AbilityComponent.execute_ability then
								local original_execute = _G.AbilityComponent.execute_ability
								
								_G.AbilityComponent.execute_ability = function(self, ability_name, ...)
									local result = original_execute(self, ability_name, ...)
									
									pcall(function()
										local unit = self._unit
										if unit and _G.Unit and _G.Unit.alive and _G.Unit.alive(unit) then
											local unit_id = tostring(unit)
											
											if spawner_abilities[unit_id] and spawner_abilities[unit_id] == ability_name then
												handle_natural_ability_usage(unit, ability_name)
											end
										end
									end)
									
									return result
								end
								
								print("[" .. MOD_NAME .. "] Alternative ability detection hook installed")
							end
						end)
					end
				end
				
				try_ability_hook()

				print("[" .. MOD_NAME .. "] All Hooked!")
				Mods.hook:remove("Game.update", deferred_hook_name)
			end

			return original_game_update_func(self, dt)
		end)
	else
	   Logger.std(MOD_NAME, "Error", "Mods.hook system not available")
	end
end

-- Register the setup function to be called when ProceduralSpawningManager loads
Mods.FileLoadCallbacks[TARGET_SCRIPT_KEY] = on_procedural_spawning_manager_loaded

-- =================================================================================================
-- END
-- =================================================================================================