-- #####################################################################################################################
-- ##### bootstrap.lua  ################################################################################################
-- #####################################################################################################################

--io.write("Loading bootstrap...")
print("[Framework] Bootstrap - Loading...")

-- Debug: read DebugEnabled flag from custom/config.ini (safe, minimal parser)
local function read_debug_flag()
    local ini_path = mod_directory .. "/config.ini"
    local f = io.open(ini_path, "r")
    if not f then return false end
    for line in f:lines() do
        -- strip whitespace
        local s = line:gsub("^%s*(.-)%s*$", "%1")
        -- skip comments and empty
        if s ~= "" and s:sub(1,1) ~= ";" and s:sub(1,1) ~= "#" and s:sub(1,2) ~= "--" then
            local k, v = s:match("^(%w+)%s*=%s*(.*)$")
            if k and k:lower() == "debugenabled" then
                v = v:lower()
                f:close()
                return v == "1" or v == "true" or v == "yes"
            end
        end
    end
    f:close()
    return false
end

local DEBUG_ENABLED = read_debug_flag()
if DEBUG_ENABLED then
    local ok, mobdebug = pcall(require, "mobdebug")
    if ok and mobdebug and mobdebug.start then
        -- connect to debugger; default ZeroBrane port is 8172
        mobdebug.start("127.0.0.1", 8172)
        print("[Framework] mobdebug started")
    else
        print("[Framework] mobdebug not found or incompatible")
    end
end
-- Define EMPTY_FUNC (required by hooks.lua)
_G.EMPTY_FUNC = function(...) end

-- Define table.clone (required by hooks.lua and other parts of the framework)
_G.table.clone = _G.table.clone or function(original)
    local copy = {}
    for k, v in pairs(original) do
        if type(v) == "table" then
            copy[k] = table.clone(v)
        else
            copy[k] = v
        end
    end
    return copy
end

-- #####################################################################################################################
-- ##### Custom implementation of file loading #########################################################################
-- #####################################################################################################################

-- This path will be set by the C++ DLL for robustness.
-- If C++ doesn't set it, it falls back to "./custom" relative to the game's CWD.
local mod_directory = _G.DLL_MOD_DIRECTORY_PATH or "./custom"

local assert = assert
local ipairs = ipairs
local loadstring = loadstring
local pairs = pairs
local pcall = pcall
local print = print
local rawget = rawget
local rawset = rawset
local select = select
local setmetatable = setmetatable
local string = string
local table = table
local tonumber = tonumber
local tostring = tostring

-- Mod initialization code --
local debug = rawget(_G, "debug")
local io = rawget(_G, "io")
local ffi = require("ffi") -- KEEP THIS LINE for LuaJIT 2.0.3 with require!

Mods = {
    file = {},
    message = {},
    lua = {
        debug = debug,
        io = io,
        ffi = ffi, -- KEEP THIS LINE for LuaJIT 2.0.3
        loadstring = loadstring,
        os = os
    }
}

-- Define Mods.file helpers BEFORE using them
local function read_or_execute(file_path, args, return_type)
    local f = io.open(file_path, "r")
    if not f then
        print("[File] ERROR: Cannot open file: " .. file_path)
        return false
    end

    local result
    if return_type == "lines" then
        result = {}
        for line in f:lines() do
            if line then
                line = line:gsub("^%s*(.-)%s*$", "%1")
                if line ~= "" and line:sub(1, 2) ~= "--" then
                    table.insert(result, line)
                end
            end
        end
    else
        result = f:read("*all")

        if return_type == "exec_result" or return_type == "exec_boolean" then
            local func, err = loadstring(result, file_path)
            if not func then
                print("[File] ERROR: loadstring failed: " .. tostring(err))
                return false
            end
            result = func()  -- safe to call now
        end
    end

    f:close()
    if return_type == "exec_boolean" then
        return true
    else
        return result
    end
end

local function handle_io(local_path, file_name, file_extension, args, safe_call, return_type)
    local file_path = Mods.file.get_file_path(local_path, file_name, file_extension)
    local ff, err_io = io.open(file_path, "r")
    if ff ~= nil then
        ff:close()
        local status, result
        if safe_call then
            status, result = pcall(function ()
                return read_or_execute(file_path, args, return_type)
            end)
            if not status then
                print("[File] Error processing '" .. file_path .. "': " .. tostring(result))
                return false
            end
        else
            result = read_or_execute(file_path, args, return_type)
        end
        return result
    else
        print("[File] ERROR: Failed to open '" .. file_path .. "'. Reason: " .. tostring(err_io))
        return false
    end
end

function Mods.file.get_file_path(local_path, file_name, file_extension)
    local file_path = mod_directory
    if local_path and local_path ~= "" then
        file_path = file_path .. "/" .. local_path
    end
    if file_name and file_name ~= "" then
        file_path = file_path .. "/" .. file_name
    end
    if file_extension and file_extension ~= "" then
        file_path = file_path .. "." .. file_extension
    else
        file_path = file_path .. ".lua"
    end
    if string.find(file_path, "\\") then
        file_path = string.gsub(file_path, "\\", "/")
    end
    return file_path
end

function Mods.file.exec(local_path, file_name, file_extension, args)
    return handle_io(local_path, file_name, file_extension, args, true, "exec_boolean")
end
function Mods.file.exec_unsafe(local_path, file_name, file_extension, args)
    return handle_io(local_path, file_name, file_extension, args, false, "exec_boolean")
end
function Mods.file.exec_with_return(local_path, file_name, file_extension, args)
    return handle_io(local_path, file_name, file_extension, args, true, "exec_result")
end
function Mods.file.exec_unsafe_with_return(local_path, file_name, file_extension, args)
    return handle_io(local_path, file_name, file_extension, args, false, "exec_result")
end
function Mods.file.dofile(file_path, args)
    return handle_io(file_path, nil, nil, args, true, "exec_result")
end
function Mods.file.read_content(file_path, file_extension)
    return handle_io(file_path, nil, file_extension, nil, true, "data")
end
function Mods.file.read_content_to_table(file_path, file_extension)
    return handle_io(file_path, nil, file_extension, nil, true, "lines")
end

Mods.file.exists = function(name)
    local f = io.open(name,"r")
    if f ~= nil then
        io.close(f)
        return true
    else
        return false
    end
end

-- Now it's safe to load logger/print module first so Logger is available for all other modules
Mods.file.exec("framework", "print")

-- Load command registration system
Mods.file.exec("framework", "commands")

-- This table will be populated by function mod scripts.
-- The C++ loader will check this table to trigger callbacks when game files are loaded.
Mods.FileLoadCallbacks = {}

-- Table to hold functions that should run after the core framework is initialized
local post_init_callbacks = {}

-- Function to register callbacks for post-initialization
function Mods.AddPostInit(func)
    if type(func) == "function" then
        table.insert(post_init_callbacks, func)
        print("[ModFramework] Registered post-init callback.")
    else
        print("[ModFramework] WARNING: Attempted to register non-function as post-init callback.")

        return false
    end
end

_G.MOD_REQUEST_RUNONCE_LOAD = false -- Initialize the global flag for runonce bypass.

-- Define Mods.RunPostInitCallbacks *before* init_mod_framework is called
-- so it's guaranteed to be available when the C++ DLL tries to find it.
function Mods.RunPostInitCallbacks()
    print("[GMF]: Re-running post-init callbacks for newly loaded mods...")
    for _, callback_func in ipairs(post_init_callbacks) do
        local success, err = pcall(callback_func)
        if not success then
            print("[GMF] ERROR: Deferred post-init callback failed: " .. tostring(err))
        end
    end
    -- IMPORTANT: Clear the callbacks if you don't want them re-run multiple times
    -- post_init_callbacks = {} -- Uncomment if you want to clear them after running
    print("[GMF]: Deferred post-init callbacks finished.")
end

-- Load remaining framework modules (these are loaded from custom/framework)
Mods.file.exec("framework", "eventbus")
Mods.file.exec("framework", "tableutils")
Mods.file.exec("framework", "callbacks")
Mods.file.exec("framework", "require")
Mods.file.exec("framework", "runonce")

-- This function will be called by the C++ DLL when appropriate.
-- NOTE: This version of init_mod_framework already calls post_init_callbacks once.
-- We'll rely on Mods.RunPostInitCallbacks for the second, C++-triggered run.
local init_mod_framework = function()
    Mods.file.exec("framework", "class")
    print("[GMF]: Initializing basic mod hook system...")

    Mods.file.exec("framework", "hook")     -- hook.lua

    -- …any other core framework loading…

    print("[GMF]: Running post init callbacks (first run from init_mod_framework)...")
    for _, callback_func in ipairs(post_init_callbacks) do
        local ok, err = pcall(callback_func)
        if not ok then
            print("[GMF] ERROR: Post init callback failed (first run): " .. tostring(err))
        end
    end
    print("[GMF]: Post init callbacks finished (first run).")
end

_G.init_mod_framework = init_mod_framework -- Expose to global for C++ call

-- #####################################################################################################################
-- ##### Dev console at startup to get logs ############################################################################
-- #####################################################################################################################

-- Remove or comment out this entire section
-- local _console_data ={
--           enabled = false,
--           original_print = print
-- }

-- -- This function will be called by the C++ DLL when appropriate.
-- local function open_dev_console()
--           if not _console_data.enabled then
--                     local print_hook_function = function(func, ...)
--                               if _console_data.enabled then
--                                         -- CommandWindow.print(...) -- This line needs 'CommandWindow' to exist in game's Lua env
--                                         func(...)
--                               else
--                                         func(...)
--                               end
--                     end


--                     print = function(...)
--                               print_hook_function(_console_data.original_print, ...)
--                     end


--                     -- CommandWindow.open("Developer console") -- This line needs 'CommandWindow' to exist in game's Lua env
--                     _console_data.enabled = true
--           end
-- end
-- _G.open_dev_console = open_dev_console -- Expose to global for C++ call


-- Removed direct calls to init_mod_framework() and open_dev_console() here.
-- The C++ DLL will call _G.init_mod_framework() and _G.open_dev_console()
-- when the game's Lua environment is fully ready.

print("[Framework] Bootstrap - Loaded!")