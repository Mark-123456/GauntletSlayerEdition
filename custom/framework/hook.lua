-- #####################################################################################################################
-- ##### hook.lua  #####################################################################################################
-- #####################################################################################################################

-- Toggle for hook debug logging
local HOOK_DEBUG = false -- Set to true to enable all Mods.hook Debug logs

-- Centralized logging helper that does NOT rely on a global 'Log'
local function print_log_info(mod_name, message)
    if HOOK_DEBUG then
        print("INFO [" .. tostring(mod_name) .. "]: " .. tostring(message));
    end
end

local function print_log_warning(mod_name, message)
    print("WARN [" .. tostring(mod_name) .. "]: " .. tostring(message));
end

-- Define a local empty function to use for templates, ensuring it's always available
local function __local_empty_func() end

-- Hook structure
MODS_HOOKS = MODS_HOOKS or {}

-- This expects Mods.lua.loadstring to be available, set in bootstrap.lua
local _loadstring = Mods.lua.loadstring or loadstring 
print_log_info("Hook Init", "Resolved _loadstring type: " .. tostring(type(_loadstring)) .. (type(_loadstring) == "function" and "" or " (likely nil/error)"))

local item_template = {
    name = "",
    func = __local_empty_func, -- Use local empty function
    hooks = {},
}

local item_hook_template = {
    name = "",
    func = __local_empty_func, -- Use local empty function
    enable = false,
    exec = __local_empty_func, -- Also ensure 'exec' is a function
}

Mods.hook = {
    --
    -- Set hook
    --
    set = function(self, mod_name, func_name, hook_func) -- Added 'self' here
        print_log_info("Mods.hook Debug", "Set called: mod_name='" .. tostring(mod_name) .. "', func_name='" .. tostring(func_name) .. "'");
        local item = Mods.hook._get_item(func_name)
        if not item then
            print_log_warning(mod_name, "Cannot hook '" .. func_name .. "': Target function not found or could not be retrieved.");
            return -- Exit if item is nil (meaning _get_func failed inside _get_item)
        end
        local item_hook = Mods.hook._get_item_hook(item, mod_name)

        print_log_info(mod_name, "Hooking " .. func_name)

        item_hook.enable = true
        item_hook.func = hook_func

        Mods.hook._patch()
    end,

    --
    -- Enable/Disable hook
    --
    enable = function(self, value, mod_name, func_name) -- Added 'self' here
        for _, item in ipairs(MODS_HOOKS) do
            if item.name == func_name or func_name == nil then
                for _, hook in ipairs(item.hooks) do
                    if hook.name == mod_name then
                        hook.enable = value
                        Mods.hook._patch()
                    end
                end
            end
        end
        return
    end,

    --
    -- Remove hook from chain
    --
    ["remove"] = function(self, func_name, mod_name) -- Added 'self' here
        for i, item in ipairs(MODS_HOOKS) do
            if item.name == func_name then
                if mod_name ~= nil then
                    for j, hook in ipairs(item.hooks) do
                        if hook.name == mod_name then
                            table.remove(item.hooks, j)
                            Mods.hook._patch()
                        end
                    end
                else
                    local success_restore, err_restore = pcall(function()
                        local parts = {}
                        for part in string.gmatch(item.name, "[^.]+") do
                            table.insert(parts, part)
                        end

                        local current_target_table = _G
                        local final_key = nil
                        for k = 1, #parts do
                            final_key = parts[k]
                            if k < #parts then
                                if type(current_target_table[final_key]) ~= "table" then
                                    error("Path part '" .. final_key .. "' in '" .. item.name .. "' is not a table during restoration.")
                                end
                                current_target_table = current_target_table[final_key]
                            end
                        end
                        current_target_table[final_key] = item.func
                    end)
                    if not success_restore then
                        print_log_warning("Mods.hook", "Failed to restore original function '" .. tostring(item.name) .. "': " .. tostring(err_restore))
                    end
                    table.remove(MODS_HOOKS, i)
                    return
                end
            end
        end
        return
    end,

    --
    -- Move hook to front of the hook chain
    --
    front = function(self, mod_name, func_name) -- Added 'self' here
        for _, item in ipairs(MODS_HOOKS) do
            if item.name == func_name or func_name == nil then
                for i, hook in ipairs(item.hooks) do
                    if hook.name == mod_name then
                        local saved_hook = table.clone(hook)
                        table.remove(item.hooks, i)
                        table.insert(item.hooks, 1, saved_hook) 
                        Mods.hook._patch()
                    end
                end
            end
        end
        return
    end,

    --
    -- Get function by function name
    --
    _get_func = function(func_name_param)
        print_log_info("Mods.hook Debug", "_get_func called for func_name_param: '" .. tostring(func_name_param) .. "'");
        local func, err = _loadstring("return " .. func_name_param);
        
        print_log_info("Mods.hook Debug", "After _loadstring for '" .. tostring(func_name_param) .. "': type(func)=" .. tostring(type(func)) .. ", err='" .. tostring(err) .. "'"); -- New debug print

        if not func then
            print_log_warning("Mods.hook", "Failed to compile chunk for _get_func '" .. tostring(func_name_param) .. "': " .. tostring(err));
            return nil;
        end
        local success, val = pcall(func); 
        if not success then
            print_log_warning("Mods.hook", "Failed to execute chunk for _get_func '" .. tostring(func_name_param) .. "': " .. tostring(val));
            return nil;
        end
        if type(val) ~= "function" then
            print_log_warning("Mods.hook", "Retrieved value for '" .. tostring(func_name_param) .. "' is not a function (type: " .. tostring(type(val)) .. ").");
            return nil; 
        end
        return val;
    end,

    --
    -- Get item by function name
    --
    _get_item = function(func_name_param)
        print_log_info("Mods.hook Debug", "_get_item called for func_name_param: '" .. tostring(func_name_param) .. "'");
        for _, item in ipairs(MODS_HOOKS) do
            if item.name == func_name_param then
                return item
            end
        end
        local item = table.clone(item_template)
        item.name = func_name_param
        item.func = Mods.hook._get_func(func_name_param)
        if not item.func then 
            print_log_warning("Mods.hook", "Returned item.func for '" .. tostring(func_name_param) .. "' is nil (from _get_func call in _get_item).");
            return nil
        end
        table.insert(MODS_HOOKS, item)
        return item
    end,

    --
    -- Get item hook by mod name
    --
    _get_item_hook = function(item, mod_name)
        print_log_info("Mods.hook Debug", "_get_item_hook called for item.name='" .. tostring(item.name) .. "', mod_name='" .. tostring(mod_name) .. "'");
        if not item then return nil end 
        for _, hook in ipairs(item.hooks) do
            if hook.name == mod_name then
                return hook
            end
        end
        local item_hook = table.clone(item_hook_template)
        item_hook.name = mod_name
        table.insert(item.hooks, 1, item_hook)
        return item_hook
    end,

    --
    -- (Internal) Helper to set a global function by its string path (e.g., "Game.update")
    --
    _set_global_by_path = function(path_str, value)
        local parts = {}
        for part in string.gmatch(path_str, "[^.]+") do
            table.insert(parts, part)
        end

        local target_table = _G
        for i = 1, #parts - 1 do
            local key = parts[i]
            if type(target_table[key]) ~= "table" then
                print_log_warning("Mods.hook", "Invalid path to set function: '" .. key .. "' is not a table in '" .. path_str .. "'")
                return false
            end
            target_table = target_table[key]
        end
        
        target_table[parts[#parts]] = value
        return true
    end,

    --
    -- (Internal) Creates the new chained function and patches the global table.
    -- This is the core of the hook system. This new version is much more performant
    -- as it avoids using the slow `loadstring` function for patching.
    --
    _patch = function()
        for _, item in ipairs(MODS_HOOKS) do
            -- This function creates the new function that will replace the original.
            -- It chains all enabled hooks together.
            local function create_patched_function(hook_item)
                return function(...)
                    -- Start with the original function as the base of the call chain.
                    local next_func_to_call = hook_item.func

                    -- Iterate through hooks in reverse to build the call chain.
                    -- The last enabled hook calls the one before it, and so on,
                    -- until the first hook calls the original function.
                    for i = #hook_item.hooks, 1, -1 do
                        local hook = hook_item.hooks[i]
                        if hook.enable then
                            local previous_func_in_chain = next_func_to_call
                            next_func_to_call = function(...)
                                return hook.func(previous_func_in_chain, ...)
                            end
                        end
                    end
                    -- Call the fully constructed chain from the beginning.
                    return next_func_to_call(...)
                end
            end

            -- Create the new patched function and assign it to the global path (e.g., "Game.update").
            local new_function = create_patched_function(item)
            Mods.hook._set_global_by_path(item.name, new_function)
        end
    end
}

Logger.framework(Logger.Module.Hook .. ": " .. Logger.Msg.Loaded)