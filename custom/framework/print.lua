-- #####################################################################################################################
-- ##### print.lua  ####################################################################################################
-- #####################################################################################################################

-- Define a global table to hold your custom print functions
_G.Logger = _G.Logger or {}

-- Define common, reusable message strings
-- Common, reusable message variables (use these directly for clarity and typo safety)

-- Standardized message templates for mod console output
Logger.Msg = {
    Loaded = "Loaded!",
    Initialized = "Initialized!",
    Hooking = "Hooking: %s",
    Hooked = "Hooked: %s",
    HookRemoved = "Hook removed[%d]",
    CallbackTriggered = "Callback triggered: %s",
    DeferredHook = "Setting up deferred hook[%d]",
    CoreTargetsDetected = "Core targets detected for: %s. Proceeding with final hook registration.",
    TemporaryHookRemoved = "Removing temporary hook: %s ('%s').",
    WaitingFor = "Waiting for %s to be available...",
    Error = "ERROR: %s",
    Info = "%s"
}

-- Aliases for convenience
Loaded = Logger.Msg.Loaded
Initialized = Logger.Msg.Initialized

-- Define common, reusable framework module names
Logger.Module = {
    Bootstrap = "Bootstrap",
    Require = "Require",
    Class = "Class",
    Hook = "Hook",
    RunOnce = "RunOnce",
    Print = "Print",
    TableUtils = "TableUtils",
    Callbacks = "Callbacks",
    Commands = "Commands",
    GMF = "GMF" -- For Global Mod Framework messages
}

-- Unified logger with aliases for simplicity
-- Helper to align messages (pad to fixed width for message type)
local function pad_right(str, len)
    str = tostring(str)
    local pad = len - #str
    if pad > 0 then
        return str .. string.rep(" ", pad)
    else
        return str
    end
end

-- Internal counter for enumerated messages per mod/message type
Logger._enum_counters = {}
local function get_enum(mod, msg_type)
    Logger._enum_counters[mod] = Logger._enum_counters[mod] or {}
    Logger._enum_counters[mod][msg_type] = (Logger._enum_counters[mod][msg_type] or 0) + 1
    return Logger._enum_counters[mod][msg_type]
end

-- Main log function with alignment and template support
Logger.log = function(label, message, ...)
    -- Pad label to 22 chars for alignment (adjust as needed)
    local padded_label = pad_right("[" .. tostring(label) .. "]", 24)
    print(padded_label .. tostring(message), ...)
end

-- Print a standardized message by type, with optional enumeration
-- For messages that need an enumerator per key (e.g. per function), allow an optional key
-- For messages that need an enumerator per call (e.g. for "WaitingFor"), auto-increment the function number
Logger.std = function(mod, msg_type, ...)
    local msg = Logger.Msg[msg_type] or msg_type
    local n = get_enum(mod, msg_type)
    -- Only enumerate for HookRemoved and DeferredHook
    if msg_type == "HookRemoved" or msg_type == "DeferredHook" then
        msg = msg:format(n, ...)
    else
        msg = msg:format(...)
    end
    Logger.log(mod, msg)
end


Logger.framework = function(message, ...)
    Logger.log("Framework", message, ...)
end
Logger.mod = function(mod_name, message, ...)
    Logger.log(mod_name, message, ...)
end
Logger.bootstrap = function(message, ...)
    Logger.log("Bootstrap", message, ...)
end
Logger.game = function(message, ...)
    Logger.log("Game", message, ...)
end

-- Usage example:
-- Logger.std("MyMod", "Hooking")
-- Logger.std("MyMod", "CallbackTriggered")
-- Logger.std("MyMod", "HookRemoved")
-- Logger.std("MyMod", "WaitingFor", "StateDeath")
-- Logger.std("MyMod", "TemporaryHookRemoved", "Game.update", "MyMod_DeferredHook")