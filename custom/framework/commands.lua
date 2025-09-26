-- #####################################################################################################################
-- ##### commands.lua  #################################################################################################
-- #####################################################################################################################

-- Console command registration system for mods
-- Allows mods to register commands that can be executed from the development console

-- Global command registry
_G.ConsoleCommands = _G.ConsoleCommands or {}

-- Command registration API
local Commands = {}

-- Register a console command
-- Usage: Commands.register("test", function(args) print("Test command executed!") end, "Description of test command")
function Commands.register(command_name, callback_func, description)
    if type(command_name) ~= "string" or command_name == "" then
        Logger.log("Commands", "ERROR: Command name must be a non-empty string")
        return false
    end
    
    if type(callback_func) ~= "function" then
        Logger.log("Commands", "ERROR: Command callback must be a function")
        return false
    end
    
    local desc = description or "No description provided"
    
    -- Store command in global registry
    _G.ConsoleCommands[command_name] = {
        func = callback_func,
        description = desc,
        registered_by = "mod"
    }
    
    return true
end

-- Unregister a console command
function Commands.unregister(command_name)
    if _G.ConsoleCommands[command_name] then
        _G.ConsoleCommands[command_name] = nil
        return true
    else
        -- Silently fail for non-existent commands
        return false
    end
end

-- Check if a command exists
function Commands.exists(command_name)
    return _G.ConsoleCommands[command_name] ~= nil
end

-- Get command info
function Commands.info(command_name)
    return _G.ConsoleCommands[command_name]
end

-- List all registered commands
function Commands.list()
    print("[Commands] === Registered Console Commands ===")
    local count = 0
    for cmd_name, cmd_data in pairs(_G.ConsoleCommands) do
        -- Just print the command name without formatting
        print("[Commands] " .. cmd_name .. " - " .. cmd_data.description)
        count = count + 1
    end
    if count == 0 then
        print("[Commands] No commands registered")
    else
        print("[Commands] Total: " .. count .. " commands")
    end
    print("[Commands] ===============================")
end

-- Execute a command (called by devconsole.cpp)
-- Returns true if command was found and executed, false if not found
function Commands.execute(input_line)
    if type(input_line) ~= "string" or input_line == "" then
        return false
    end
    
    -- Parse command and arguments
    local parts = {}
    for part in input_line:gmatch("%S+") do
        table.insert(parts, part)
    end
    
    if #parts == 0 then
        return false
    end
    
    local command_name = parts[1]
    local args = {}
    for i = 2, #parts do
        table.insert(args, parts[i])
    end
    
    -- Check if command exists
    local command_data = _G.ConsoleCommands[command_name]
    if not command_data then
        return false -- Command not found
    end
    
    -- Execute the command
    local success, error_msg = pcall(command_data.func, args)
    if not success then
        print("[Commands] ERROR executing command '" .. command_name .. "': " .. tostring(error_msg))
    end
    
    return true -- Command was found (even if it errored)
end

-- Helper function to parse arguments with type conversion
function Commands.parseArgs(args, expected_types)
    if not args or not expected_types then
        return args or {}
    end
    
    local parsed = {}
    for i, expected_type in ipairs(expected_types) do
        local arg = args[i]
        if not arg then
            break
        end
        
        if expected_type == "number" then
            local num = tonumber(arg)
            if num then
                table.insert(parsed, num)
            else
                print("[Commands] WARNING: Expected number for argument " .. i .. ", got '" .. arg .. "'")
                table.insert(parsed, arg) -- Keep as string
            end
        elseif expected_type == "boolean" then
            if arg:lower() == "true" or arg == "1" then
                table.insert(parsed, true)
            elseif arg:lower() == "false" or arg == "0" then
                table.insert(parsed, false)
            else
                print("[Commands] WARNING: Expected boolean for argument " .. i .. ", got '" .. arg .. "'")
                table.insert(parsed, arg) -- Keep as string
            end
        else
            table.insert(parsed, arg) -- Keep as string
        end
    end
    
    return parsed
end

-- Built-in help command
Commands.register("help", function(args)
    if args and args[1] then
        -- Show help for specific command
        local cmd_name = args[1]
        local cmd_data = _G.ConsoleCommands[cmd_name]
        if cmd_data then
            print("[Help] Command: " .. cmd_name)
            print("[Help] Description: " .. cmd_data.description)
            print("[Help] Registered by: " .. cmd_data.registered_by)
        else
            print("[Help] Command '" .. cmd_name .. "' not found")
        end
    else
        -- Show all commands
        Commands.list()
        print("[Help] Type 'help <command>' for details about a specific command")
    end
end, "Show help for commands. Usage: help [command_name]")

-- Built-in command list command
Commands.register("commands", function(args)
    Commands.list()
end, "List all registered console commands")

-- Make Commands globally available
_G.Commands = Commands

-- Use proper logging format
Logger.std("Commands", "Loaded")

return Commands