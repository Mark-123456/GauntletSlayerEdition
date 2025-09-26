-- =================================================================================================
-- Author: Skapp
-- Purpose: Food and potions are no longer destroyed
-- =================================================================================================

local MOD_NAME = "NoInstantFoodBreak"

-- Initialize logging for this mod (deferred until framework is ready)
local logger = nil
local function get_logger()
    if not logger then
        if Mods and type(Mods) == "table" and Mods.logger and type(Mods.logger) == "table" and Mods.logger.get_logger then
            logger = Mods.logger.get_logger(MOD_NAME)
        end
    end
    return logger
end

local function log_message(message)
    local log = get_logger()
    if log then
        log:info(message)
    end
end

-- ------------------------------------------------------------------------------------------------
log_message("Loaded")

local original_require = require
local SAFE_NAMES = {
    food_base = true, apple = true, turkey = true, ham = true, potion_blue = true, smashable_generic = true
}

local function is_foodlike(obj, path_or_name)
    if type(obj) ~= "table" then return false end
    local stat_type = obj.stat_type or (obj.settings and obj.settings.stat_type)
    if stat_type == "food" or stat_type == "potion" then return true end
    if obj.health_boost or obj.golden_feather_unit then return true end
    if SAFE_NAMES[path_or_name] then return true end
    return false
end

local function make_food_indestructible(tbl)
    if type(tbl) ~= "table" then return end
    tbl.break_food = false
    tbl.instakill_on = {}
    for _, method in ipairs({"destroy", "break", "kill"}) do
        if type(tbl[method]) == "function" then
            tbl[method] = function(...) return end
        end
    end
end

-- Simple require override for food/potion patching (server-side)
require = function(path, ...)
    local result = original_require(path, ...)
    if type(result) == "table" and is_foodlike(result, path) then
        if not result._no_instant_break_patched then
            make_food_indestructible(result, path)
            result._no_instant_break_patched = true
            log_message("Patched indestructible food/potion: " .. tostring(path))
        end
    end
    return result
end