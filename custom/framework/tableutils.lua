-- #####################################################################################################################
-- ##### table_utils.lua  ##############################################################################################
-- #####################################################################################################################

-- Table manipulation utilities to reduce boilerplate when modifying tables in hooks
--
-- USAGE GUIDELINES:
-- TableUtils eliminates boilerplate for creating new data structures
-- TableUtils works great for merging configuration objects and non-engine tables  
-- TableUtils can't replace engine object references - modify engine tables in-place instead
-- Hybrid approach: use TableUtils where safe, use in-place modification where required
--
local TableUtils = {}

--
-- Merge changes into an existing table, preserving original values for unspecified keys
-- Usage: local modified_table = TableUtils.merge(original_table, {field_to_change = new_value})
--
function TableUtils.merge(original, changes)
    if type(original) ~= "table" or type(changes) ~= "table" then
        return original
    end
    
    local result = {}
    
    -- Copy all original values
    for k, v in pairs(original) do
        if type(v) == "table" then
            result[k] = TableUtils.clone(v) -- Deep copy tables
        else
            result[k] = v
        end
    end
    
    -- Apply changes
    for k, v in pairs(changes) do
        if type(v) == "table" and type(result[k]) == "table" then
            result[k] = TableUtils.merge(result[k], v) -- Recursive merge for nested tables
        else
            result[k] = v
        end
    end
    
    return result
end

--
-- Create a modified copy of a table with only specific fields changed
-- Usage: local modified_table = TableUtils.modify(original_table, "field_name", new_value, "other_field", other_value)
--
function TableUtils.modify(original, ...)
    if type(original) ~= "table" then
        return original
    end
    
    local args = {...}
    if #args % 2 ~= 0 then
        print("[TableUtils] WARNING: modify() requires an even number of arguments (key-value pairs)")
        return original
    end
    
    local changes = {}
    for i = 1, #args, 2 do
        changes[args[i]] = args[i + 1]
    end
    
    return TableUtils.merge(original, changes)
end

--
-- Deep clone a table (already exists in bootstrap but adding here for completeness)
--
function TableUtils.clone(original)
    if type(original) ~= "table" then
        return original
    end
    
    local copy = {}
    for k, v in pairs(original) do
        if type(v) == "table" then
            copy[k] = TableUtils.clone(v) -- Recursive clone
        else
            copy[k] = v
        end
    end
    return copy
end

--
-- Apply a patch object to a table (useful for complex modifications)
-- Supports nested path notation: {"abilities.shadow_burn.events[1].loop.count", 100}
--
function TableUtils.patch(original, patches)
    if type(original) ~= "table" or type(patches) ~= "table" then
        return original
    end
    
    local result = TableUtils.clone(original)
    
    for path, value in pairs(patches) do
        TableUtils._set_nested_value(result, path, value)
    end
    
    return result
end

--
-- Internal helper to set nested values using dot notation
-- Supports array indexing with [n] notation
--
function TableUtils._set_nested_value(table_ref, path, value)
    local parts = {}
    
    -- Parse the path, handling array indices
    for part in string.gmatch(path, "[^.]+") do
        local key, index = string.match(part, "([^%[]+)%[(%d+)%]")
        if key and index then
            table.insert(parts, key)
            table.insert(parts, tonumber(index))
        else
            table.insert(parts, part)
        end
    end
    
    local current = table_ref
    for i = 1, #parts - 1 do
        local key = parts[i]
        if type(current[key]) ~= "table" then
            current[key] = {}
        end
        current = current[key]
    end
    
    current[parts[#parts]] = value
end

--
-- Convenience function for hook return value modification
-- This is specifically designed for use in hooks where you want to modify the return value
--
function TableUtils.hook_modify(original_result, modifications)
    if type(original_result) == "table" then
        return TableUtils.merge(original_result, modifications)
    else
        -- If the original result isn't a table, just return the modifications
        return modifications
    end
end

--
-- Create a builder pattern for complex table modifications
-- Usage: local builder = TableUtils.builder(original_table)
--        builder:set("field", value):merge({other_field = other_value}):build()
--
function TableUtils.builder(original)
    local builder = {
        _table = TableUtils.clone(original or {})
    }
    
    function builder:set(key, value)
        self._table[key] = value
        return self
    end
    
    function builder:merge(changes)
        self._table = TableUtils.merge(self._table, changes)
        return self
    end
    
    function builder:patch(patches)
        self._table = TableUtils.patch(self._table, patches)
        return self
    end
    
    function builder:build()
        return self._table
    end
    
    return builder
end

-- Make TableUtils globally available
_G.TableUtils = TableUtils

Logger.framework(Logger.Module.TableUtils .. ": " .. Logger.Msg.Loaded)

return TableUtils