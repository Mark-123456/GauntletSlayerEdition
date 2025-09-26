-- #####################################################################################################################
-- ##### runonce.lua  ##################################################################################################
-- #####################################################################################################################

-- Capture the original exec function before overriding
local original_exec = Mods.file.exec
Mods._loaded_mods = Mods._loaded_mods or {}

Mods.file.exec = function(local_path, file_name, ...)
    local key = (local_path or "") .. "/" .. (file_name or "")

    -- === NEW LOGIC: Check for the global bypass flag ===
    if _G.MOD_REQUEST_RUNONCE_LOAD then
        print("[RunOnce] Bypassing runonce for file requested by global flag: " .. key)
        _G.MOD_REQUEST_RUNONCE_LOAD = false -- Reset the flag immediately after use!
        return original_exec(local_path, file_name, ...) -- Call the original, unguarded function
    end
    -- ===================================================

    if Mods._loaded_mods[key] then
        print("[RunOnce] Already loaded: " .. key)
        return
    end

    print("[RunOnce] Calling exec_with_return for: " .. key)
    local func = Mods.file.exec_with_return(local_path, file_name, nil, ...)
    print("[RunOnce] exec_with_return returned: " .. tostring(func))

    if type(func) == "function" then
        print("[RunOnce] Attempting to call the returned function for: " .. key)
        local ok, err = pcall(func)
        if not ok then
            print("[RunOnce] ERROR in " .. key .. ": " .. tostring(err))
            return
        end
        print("[RunOnce] Loaded (init function): " .. key)
    else
        print("[RunOnce] Loaded (plain script): " .. key)
    end

    Mods._loaded_mods[key] = true
    print("[RunOnce] File '" .. key .. "' marked as loaded.")
end

Logger.framework(Logger.Module.RunOnce .. ": " .. Logger.Msg.Loaded)