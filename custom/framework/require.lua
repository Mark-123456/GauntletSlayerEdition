-- #####################################################################################################################
-- ##### require.lua  ##################################################################################################
-- #####################################################################################################################
-- NOTE: For custom modules, aways use Mods.file.dofile or Mods.file.exec instead of require.

local Mods = Mods
Mods.original_require = Mods.original_require or require

local original_require = Mods.original_require
local get_file_path = Mods.file.get_file_path
local file_exists = Mods.file.exists
local mod_dofile = Mods.file.dofile
local package_loaded = package.loaded

require = function(filepath, ...)
	-- 1. Check if the module is already loaded to prevent infinite recursion.
	if package_loaded[filepath] then
		return package_loaded[filepath]
	end

	-- 2. Check if a mod override for the file exists.
	local mod_path = get_file_path(filepath, nil)
	if file_exists(mod_path) then
		-- Temporarily mark the module as loaded to break recursive require loops.
		package_loaded[filepath] = true
		local success, result = pcall(mod_dofile, filepath)
		-- Store the actual result of the module execution. If it failed, store nil so it can be retried.
		package_loaded[filepath] = success and result or nil
		return result
	end

	-- 3. If no mod override is found, fall back to the original game's require function.
	return original_require(filepath, ...)
end

Logger.framework(Logger.Module.Require .. ": " .. Logger.Msg.Loaded)