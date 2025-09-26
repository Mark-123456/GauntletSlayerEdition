-- =================================================================================================
-- Author: SavageDuck26
-- Version: 2.1
-- Purpose: Makes all enemies twice as fast
-- =================================================================================================

local MOD_NAME = "Sprinters"
local SPEED_MULTIPLIER = 2.0

print("[" .. MOD_NAME .. "] She's a runner she's a trackstar...")

Mods.hook:set(MOD_NAME, "require", function(orig, path, ...)
    local result = orig(path, ...)
    
    -- Debug: Print all loaded files to see what paths are being used
    if string.find(path, "characters/") then
        print("[" .. MOD_NAME .. "] Loading: " .. path)
    end

    -- Hook all enemy base files to modify movement speed
    local enemy_files = {
        "characters/skeleton_base",
        "characters/cultist_base", 
        "characters/blob_base",
        "characters/grunt_base",
        "characters/mummy_base",
        "characters/orc_base",
        "characters/swamp_base",
        "characters/lizard_base",
        "characters/demon_base",
        "characters/ghost_enemy_base",
        "characters/turret_base",
        "characters/spawner_base"
    }

    for _, enemy_file in ipairs(enemy_files) do
        if path == enemy_file and result then
            if result.movespeed then
                result.movespeed = result.movespeed * SPEED_MULTIPLIER
            end
            if result.max_movespeed then
                result.max_movespeed = result.max_movespeed * SPEED_MULTIPLIER
            end
        end
    end

    -- Hook individual enemy types that inherit from base files
    local individual_enemies = {
        "characters/skeleton_soldier/skeleton_soldier",
        "characters/skeleton_warrior/skeleton_warrior", 
        "characters/skeleton_commander/skeleton_commander",
        "characters/skeleton_defender/skeleton_defender",
        "characters/mummy_risen/mummy_risen",
        "characters/mummy_bloated/mummy_bloated",
        "characters/mummy_giant/mummy_giant",
        "characters/mummy_priest/mummy_priest",
        "characters/cultist_novice/cultist_novice",
        "characters/cultist_zealot/cultist_zealot",
        "characters/cultist_sorcerer/cultist_sorcerer",
        "characters/cultist_armor/cultist_armor",
        "characters/orc_melee/orc_melee",
        "characters/orc_juggernaut/orc_juggernaut",
        "characters/grunt_scavenger/grunt_scavenger",
        "characters/grunt_shaman/grunt_shaman",
        "characters/demon_melee/demon_melee",
        "characters/demon_heavy/demon_heavy",
        "characters/demon_ranged/demon_ranged",
        "characters/ghost/ghost",
        "characters/spider_warrior/spider_warrior",
        "characters/spider_hatchling/spider_hatchling",
        "characters/spider_queen/spider_queen",
        "characters/lake_dweller/lake_dweller",
        "characters/living_statue/living_statue",
        "characters/necromancer/necromancer",
        "characters/lich/lich",
        "characters/relic_gargoyle/relic_gargoyle"
    }

    for _, enemy_file in ipairs(individual_enemies) do
        if path == enemy_file and result then
            if result.movespeed then
                result.movespeed = result.movespeed * SPEED_MULTIPLIER
            end
            if result.max_movespeed then
                result.max_movespeed = result.max_movespeed * SPEED_MULTIPLIER
            end
        end
    end

    return result
end)