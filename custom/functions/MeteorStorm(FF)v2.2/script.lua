-- =================================================================================================
-- Author: SavageDuck26
-- Version: 2.2
-- Purpose: Adds lava levels meteors
-- =================================================================================================

local MOD_NAME = "MeteorStorm"

-- CONFIG: Choose your meteor storm intensity
-- Options: "Easy", "Medium", "Hard", "Impossible", "Hell"
local METEOR_INTENSITY = "Medium" -- <----------------- Change difficulty here (Medium is default)

-- CONFIG: Friendly fire setting for meteor explosions
-- true = on, false = off
local friendly_fire_on = true

local DIFFICULTY_CONFIGS = {
	Easy = {
		cooldown_min = 1.0,
		time_until_max = 60,
		cooldown_range_min = { [1] = 2, [4] = 2 },
		cooldown_range_max = { [1] = 4, [4] = 4 },
		RAD_SETTING = 2.5,
		FF_SETTING = friendly_fire_on,
		-- Easy (Half intensity)
	},
	Medium = {
		cooldown_min = 0.5,
		time_until_max = 30,
		cooldown_range_min = { [1] = 1, [4] = 1 },
		cooldown_range_max = { [1] = 2, [4] = 2 },
		RAD_SETTING = 2.75,
		FF_SETTING = friendly_fire_on,
		-- Medium (Normal intensity)
	},
	Hard = {
		cooldown_min = 0.25,
		time_until_max = 15,
		cooldown_range_min = { [1] = 0.5, [4] = 0.5 },
		cooldown_range_max = { [1] = 1, [4] = 1 },
		RAD_SETTING = 3,
		FF_SETTING = friendly_fire_on,
		-- Hard (Double intensity)
	},
	Impossible = {
		cooldown_min = 0.125,
		time_until_max = 7.5,
		cooldown_range_min = { [1] = 0.2, [4] = 0.2 },
		cooldown_range_max = { [1] = 0.4, [4] = 0.4 },
		RAD_SETTING = 3.25,
		FF_SETTING = friendly_fire_on,
		-- Impossible (Quadruple intensity)
	},
	Hell = {
		cooldown_min = 0.05,
		time_until_max = 3.5,
		cooldown_range_min = { [1] = 0.1, [4] = 0.1 },
		cooldown_range_max = { [1] = 0.2, [4] = 0.2 },
		RAD_SETTING = 3.5,
		FF_SETTING = friendly_fire_on,
		-- Hell (Octuple intensity)
	},
}

local config = DIFFICULTY_CONFIGS[METEOR_INTENSITY] or DIFFICULTY_CONFIGS.Medium

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)
	if path == "lua/settings/ai_settings" and AIFloorSettings and result then
        --print("[" .. MOD_NAME .. "] ai_settings.lua loaded – adding firebomb spawning for lava endless floors")
		local lava_endless_firebomb_settings = {
			spawn_interval_min = {
				[1] = 10,
				[4] = 10,
			},
			spawn_interval_max = {
				[1] = 15,
				[4] = 15,
			},
			count_min = {
				[1] = 4,
				[4] = 8,
			},
			count_max = {
				[1] = 15,
				[4] = 30,
			},
			monsters = {},
			spawn_firebombs = {
				cooldown_min = config.cooldown_min,
				time_until_max = config.time_until_max,
				cooldown_range_min = config.cooldown_range_min,
				cooldown_range_max = config.cooldown_range_max,
			},
		}
		AIFloorSettings.lava_endless_01_temple = lava_endless_firebomb_settings
		AIFloorSettings.lava_endless_02_demon = lava_endless_firebomb_settings
		AIFloorSettings.lava_endless_03_temple_mixed = lava_endless_firebomb_settings
		AIFloorSettings.lava_endless_04_demon_mixed = lava_endless_firebomb_settings
	end

	if path == "gameobjects/procedural_floors/firebomb" and result then
		local event = result.abilities.firebomb_explode.events and result.abilities.firebomb_explode.events[1]
		if event then
			event.friendly_fire = config.FF_SETTING
			event.radius = config.RAD_SETTING
		end
	end
	return result
end)

local TEXT_CONFIG = {
	Easy = "I'm too young to die!",
	Medium = "Big fan of classics huh?",
	Hard = "A little spice can be nice.",
	Impossible = "Someone's got a death wish.",
	Hell = "I'm a big fan of whatever's wrong with you."
}	

print("[" .. MOD_NAME .. "] " ..TEXT_CONFIG[METEOR_INTENSITY].. " (Difficulty set to "..METEOR_INTENSITY..")")