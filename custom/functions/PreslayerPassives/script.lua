-- =================================================================================================
-- Author: Skapp
-- Purpose: Enables the Preslayer passive abilities in the Slayer version by injecting
-- a simplified get_perk function and the required perk data. (For warrior and valkyrie currently)
-- =================================================================================================

local MOD_NAME = "PreslayerPassives"

-- Initialize logger for this mod
local mod_logger = nil
if Mods and type(Mods) == "table" and Mods.logger and type(Mods.logger) == "table" and Mods.logger.get_logger then
    local success, result = pcall(function()
        return Mods.logger.get_logger(MOD_NAME)
    end)
    if success and result then
        mod_logger = result
    end
end

-- Helper function to log messages (uses the framework logger if available)
local function log_message(level, message)
    if mod_logger then
        mod_logger:log(message, level)
    end
end

-- ------------------------------------------------------------------------------------------------
-- Log that the mod has loaded
log_message("INFO", "Loaded")

-- =========================
-- IMMEDIATE SPAM FIX - RUNS NOW
-- =========================
local function immediate_spam_fix()
    local pm = rawget(_G, "PerkManager")
    if pm and pm.get_perk then
        log_message("INFO", "IMMEDIATE FIX: Overriding spammy get_perk function NOW")
        
        -- Store original function
        local original_get_perk = pm.get_perk
        
        -- Replace with non-spammy version
        function pm:get_perk(unit_or_goid, perk_id)
            -- Return hardcoded values immediately for preslayer passives
            if perk_id == "hardened_champion" then
                return 0.2
            elseif perk_id == "scarred_veteran" then
                return 0.5
            elseif perk_id == "artful_dodger" then
                return 100
            elseif perk_id == "curse_of_the_undying" then
                return 120
            elseif perk_id == "accomplished_master" then
                return 18
            end
            
            -- For other perks, just return nil to avoid spam
            return nil
        end
        
        log_message("INFO", "IMMEDIATE FIX: Spam stopped, hardcoded values active")
        return true
    end
    return false
end

-- Try to fix it immediately
if not immediate_spam_fix() then
    log_message("Immediate fix failed, will try again in deferred init")
end

-- =========================
-- Perk Data Injection
-- =========================
local function inject_perk_data()
	local pm = rawget(_G, "PerkManager")
    if not pm then 
        log_message("Cannot inject perk data: PerkManager not found")
        return 
    end
	if not pm.PERK_SETTINGS then pm.PERK_SETTINGS = {} end
	local ps = pm.PERK_SETTINGS
	
    log_message("INFO", "Injecting perk data...")
	
	if not ps.hardened_champion then
		ps.hardened_champion = { 
			{ value = 0.2 }, 
			{ value = 0.25 }, 
			{ value = 0.3 }, 
			hero = "warrior" 
		}
    log_message("INFO", "Injected hardened_champion perk data")
	else
    log_message("INFO", "hardened_champion already exists, checking values...")
		for i, setting in ipairs(ps.hardened_champion) do
            log_message("INFO", "hardened_champion[" .. i .. "].value = " .. tostring(setting.value))
		end
	end
	
	if not ps.scarred_veteran then
		ps.scarred_veteran = { 
			{ value = 0.5 }, 
			{ value = 0.35 }, 
			{ value = 0.2 }, 
			hero = "valkyrie" 
		}
    log_message("INFO", "Injected scarred_veteran perk data")
	else
    log_message("INFO", "scarred_veteran already exists")
	end
	
    log_message("INFO", "Perk data injection complete")
end

-- =========================
-- Missing/Simplified Function Injection
-- =========================
local function add_missing_perk_manager_functions()
    local pm = rawget(_G, "PerkManager")
    if not pm then
        log_message("ERROR", "Cannot add missing functions: PerkManager not found.")
        return
    end

    if pm.get_perk then
        log_message("INFO", "PerkManager.get_perk already exists. Skipping injection.")
        return
    end

    log_message("INFO", "Injecting missing get_perk function into PerkManager...")

    -- Throttling for log spam prevention
    local last_log_time = {}
    local LOG_THROTTLE_SECONDS = 5

    function pm:get_perk(unit_or_goid, perk_id)
        local current_time = _G.GAME_TIME or 0
        local should_log = false
        local log_key = tostring(perk_id) .. "_" .. tostring(unit_or_goid)
        
        if not last_log_time[log_key] or (current_time - last_log_time[log_key]) > LOG_THROTTLE_SECONDS then
            should_log = true
            last_log_time[log_key] = current_time
        end
        
        if should_log then
            log_message("INFO", "--- get_perk START for " .. tostring(perk_id) .. " ---")
        end
        
        if not unit_or_goid or not perk_id then 
            if should_log then log_message("INFO", "get_perk: missing unit or perk_id") end
            return nil 
        end

        local perk_settings = self.PERK_SETTINGS[perk_id]
        if not perk_settings then 
            if should_log then log_message("INFO", "get_perk: perk_settings not found for " .. tostring(perk_id)) end
            return nil 
        end
        
        if should_log then
            log_message("INFO", "get_perk: perk_settings for " .. tostring(perk_id) .. ": " .. tostring(perk_settings))
            log_message("INFO", "get_perk: perk_settings.hero = " .. tostring(perk_settings.hero))
        end

        local _, avatar_type
        for _, player_info in PlayerManager:players_iterator() do
            if player_info.go_id == unit_or_goid or player_info.avatar_unit == unit_or_goid or player_info.player_unit == unit_or_goid then
                avatar_type = player_info.avatar_type
                break
            end
        end
    if should_log then log_message("INFO", "get_perk: found avatar_type: " .. tostring(avatar_type)) end

        if perk_settings.hero and perk_settings.hero ~= avatar_type then
            if should_log then log_message("INFO", "get_perk: hero mismatch. Perk is for " .. tostring(perk_settings.hero) .. ", but avatar is " .. tostring(avatar_type)) end
            return nil
        end

        -- For preslayer passives, return the first level value directly (passive effect)
        if perk_id == "hardened_champion" or perk_id == "scarred_veteran" or perk_id == "artful_dodger" or perk_id == "curse_of_the_undying" or perk_id == "accomplished_master" then
            local first_setting = perk_settings[1]
            if should_log then
                log_message("INFO", "get_perk: PRESLAYER PASSIVE CHECK for " .. perk_id)
                log_message("INFO", "get_perk: first_setting = " .. tostring(first_setting))
                if first_setting then
                    log_message("INFO", "get_perk: first_setting.value = " .. tostring(first_setting.value))
                    log_message("INFO", "get_perk: first_setting.limit = " .. tostring(first_setting.limit))
                    for key, val in pairs(first_setting) do
                        log_message("INFO", "get_perk: first_setting[" .. tostring(key) .. "] = " .. tostring(val))
                    end
                end
            end
            
            if first_setting and first_setting.value then
                if should_log then log_message("get_perk: returning passive value: " .. tostring(first_setting.value)) end
                return first_setting.value
            else
                -- Fallback: return hardcoded values for our preslayer passives
                if should_log then log_message("get_perk: first_setting.value is nil, using hardcoded fallback") end
                if perk_id == "hardened_champion" then
                    if should_log then log_message("get_perk: returning hardcoded hardened_champion value: 0.2") end
                    return 0.2
                elseif perk_id == "scarred_veteran" then
                    if should_log then log_message("get_perk: returning hardcoded scarred_veteran value: 0.5") end
                    return 0.5
                end
            end
        end

        -- Original logic for other perks
        local max_value = 0
        for i, setting in ipairs(perk_settings) do
            if should_log then log_message("get_perk: iterating, i=" .. i .. ", setting=" .. tostring(setting) .. ", setting.value=" .. tostring(setting.value)) end
            if setting.value and setting.value > max_value then
                max_value = setting.value
            end
        end
    if should_log then log_message("get_perk: found max_value: " .. tostring(max_value)) end

        local result = max_value > 0 and max_value or nil
        if should_log then log_message("--- get_perk END, returning: " .. tostring(result) .. " ---") end
        return result
    end
    log_message("get_perk function injected successfully.")
end

-- =========================
-- Preslayer Logic Implementation
-- =========================
local function preslayer_update_passive_perk_warrior(self, unit, state, context)
    local pm = rawget(_G, "PerkManager")
    if not pm or not pm.get_perk then return end
    local perk = pm:get_perk(unit, "hardened_champion")
    if not perk then return end
    local damage_state = EntityAux.state_master(unit, "avatar_damage_receiver")
    if not damage_state then return end
    local alive = damage_state.alive ~= false and damage_state.hitpoints > 0
    local should_be_active = alive and damage_state.hitpoints < perk * damage_state.max_hitpoints
    if should_be_active and not state.passive_perk_active then
        Unit.flow_event(unit, "hardened_champion_activate")
        state.next_heal_time = _G.GAME_TIME + 1 -- Start healing after 1 second
    log_message("Hardened Champion activated for warrior, healing will start at: " .. tostring(state.next_heal_time))
    elseif not should_be_active and state.passive_perk_active then
        Unit.flow_event(unit, "hardened_champion_deactivate")
    log_message("Hardened Champion deactivated for warrior")
    end
    state.passive_perk_active = should_be_active
    if state.passive_perk_active and _G.GAME_TIME >= (state.next_heal_time or 0) then
        state.next_heal_time = _G.GAME_TIME + 1
        -- Directly heal by setting hitpoints (like the original preslayer code)
        local new_hp = math.min(damage_state.hitpoints + 1, damage_state.max_hitpoints)
        if damage_state.hitpoints_protected and damage_state.hitpoints_protected.set then
            damage_state.hitpoints_protected:set(new_hp)
        end
        damage_state.hitpoints = new_hp
        damage_state.dirty = true
    log_message("Hardened Champion healed warrior: " .. tostring(damage_state.hitpoints) .. "/" .. tostring(damage_state.max_hitpoints))
    end
end

local function preslayer_update_passive_perk_valkyrie(self, unit, state, context)
    local pm = rawget(_G, "PerkManager")
    if not pm or not pm.get_perk then return end
    local perk = pm:get_perk(unit, "scarred_veteran")
    if not perk then return end
    local damage_state = EntityAux.state(unit, "avatar_damage_receiver")
    if not damage_state or damage_state.hitpoints == 0 then return end
    local should_be_active = damage_state.hitpoints < 0.3 * damage_state.max_hitpoints
    if should_be_active and not state.passive_perk_active then
    Unit.flow_event(unit, "scarred_veteran_activate")
    elseif not should_be_active and state.passive_perk_active then
    Unit.flow_event(unit, "scarred_veteran_deactivate")
    end
    state.passive_perk_active = should_be_active
end

-- =========================
-- Hook Installation
-- =========================
local function install_hooks()
    Mods.hook:set(MOD_NAME, "AvatarComponent.update_masters", function(original_func, self, entities, dt)
        original_func(self, entities, dt)
        for unit, context in pairs(entities) do
            if context and context.settings then
                local avatar_type = context.settings.avatar_type
                if avatar_type == "warrior" then
                    preslayer_update_passive_perk_warrior(self, unit, context.state, context)
                elseif avatar_type == "valkyrie" then
                    preslayer_update_passive_perk_valkyrie(self, unit, context.state, context)
                end
            end
        end
    end)

    Mods.hook:set(MOD_NAME, "AvatarDamageReceiverComponent.calculate_damage", function(original_func, self, unit, state, context, damage, hit_settings)
        local new_damage = original_func(self, unit, state, context, damage, hit_settings)
        local pm = rawget(_G, "PerkManager")
        if not pm or not pm.get_perk then return new_damage end
        local perk = pm:get_perk(unit, "scarred_veteran")
        if perk and state and state.hitpoints and state.max_hitpoints and state.hitpoints < 0.3 * state.max_hitpoints then
            new_damage = new_damage * perk
        end
        return math.round(new_damage)
    end)
    log_message("Preslayer passive logic hooks installed successfully.")
end

-- =========================
-- Deferred Initialization
-- =========================
local initialized = false
local function deferred_main()
    if initialized then return end
    if rawget(_G, "PerkManager") and rawget(_G, "AvatarComponent") and rawget(_G, "AvatarDamageReceiverComponent") then
        initialized = true
        pcall(add_missing_perk_manager_functions)
        pcall(inject_perk_data)
        
        -- IMMEDIATE HOTFIX: Override the get_perk function even if it already exists
        local pm = rawget(_G, "PerkManager")
        if pm then
            log_message("HOTFIX: Overriding existing get_perk function to stop spam and add hardcoded values")
            
            -- Throttling for log spam prevention
            local last_log_time = {}
            local LOG_THROTTLE_SECONDS = 5
            
            function pm:get_perk(unit_or_goid, perk_id)
                -- Immediate hardcoded returns for preslayer passives to stop spam
                if perk_id == "hardened_champion" then
                    return 0.2
                elseif perk_id == "scarred_veteran" then
                    return 0.5
                elseif perk_id == "artful_dodger" then
                    return 100
                elseif perk_id == "curse_of_the_undying" then
                    return 120
                elseif perk_id == "accomplished_master" then
                    return 18
                end
                
                -- For other perks, use simplified logic with throttling
                local current_time = _G.GAME_TIME or 0
                local should_log = false
                local log_key = tostring(perk_id) .. "_" .. tostring(unit_or_goid)
                
                if not last_log_time[log_key] or (current_time - last_log_time[log_key]) > LOG_THROTTLE_SECONDS then
                    should_log = true
                    last_log_time[log_key] = current_time
                end
                
                if not unit_or_goid or not perk_id then 
                    return nil 
                end

                local perk_settings = self.PERK_SETTINGS and self.PERK_SETTINGS[perk_id]
                if not perk_settings then 
                    return nil 
                end
                
                -- Simplified logic without spam
                local max_value = 0
                for i, setting in ipairs(perk_settings) do
                    if setting.value and setting.value > max_value then
                        max_value = setting.value
                    end
                end
                
                return max_value > 0 and max_value or nil
            end
            
            log_message("HOTFIX: get_perk function override complete")
        end
        
    pcall(install_hooks)
    Mods.hook:remove("Game.update", MOD_NAME .. "_DeferredHook")
    log_message("Core components detected. Preslayer passives initialized with HOTFIX.")
    end
end

-- Register for screen main menu load callback using C++ system
Mods.registerFileLoadCallback("lua.menu.screen_main_menu", function(...)
    -- Our deferred initialization
    log_message("ScreenMainMenu loaded. Setting up deferred initialization.")
    if rawget(_G, "Mods") and rawget(_G, "Mods").hook then
        Mods.hook:set(MOD_NAME .. "_DeferredHook", "Game.update", function(original_game_update, self, dt)
            pcall(deferred_main)
            return original_game_update(self, dt)
        end)
    else
        log_message("Mods.hook system not found. Cannot initialize.")
    end
end)