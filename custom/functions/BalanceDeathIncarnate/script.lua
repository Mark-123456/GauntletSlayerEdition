-- =============================================================================
-- Author: Skapp
-- Purpose: Settings to balance Death Incarnate (Gorgoth)
-- =============================================================================

local MOD_NAME = "BalanceDeathIncarnate"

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

-- Register for framework ready callback (no specific file needed)
Mods.registerFileLoadCallback("lua.states.state_game", function()
    log_message("Loaded")
end)

-- Configuration options for BalanceDeathIncarnate
local config = {
    disable_appear = true,
    movespeed = 3,
    movespeed_min = 0,
    movespeed_max = 4,
    mass = 100,
    scale = 1.2,
    variation = 0,
    always_ignore_knockbacks = true,
    can_move_through_walls = true,
    refresh_target_time = 0.25,
    start_state = "appear",
    speed = 3.5,
    acceleration = 100,
    constrained_by_ground = false,

    dive = {
        damage_amount = 100,
        instakill = true,
        can_be_blocked = false,
        duration = 30,
    },

    drainfield = {
        enabled = true,
        mode = "infinite",
        damage_per_second = 5,
        radius = 5,
    },

    timings = {
        appear = 3,
        battle = 12,
        disappear = 3,
        hide = 8,
    },
}

local POSSIBLE_KEYS = {
    "state_death",
    "source.state_death",
    "lua.ai_states.state_death",
    "death.state_death",
}

local function install_hooks()
    log_message("Hooking StateDeath.dive_enter (TableUtils version)")

    Mods.hook:set(MOD_NAME, "StateDeath.dive_enter", function(orig, component, unit, context)
        -- Don't dive if target is invincible (e.g., jumping)
        if UnitPropertyAux.get_ref(context.state.target_unit, "invincible") then
            log_message("Skipped dive on invincible target")
            return
        end

        -- Apply character-level settings to the unit's settings where available
        local settings = context.settings
        if settings and settings.abilities and settings.abilities.dive then
            local dive = settings.abilities.dive
            
            -- TABLEUTILS MAGIC: Replace boilerplate with clean merge for duration
            dive = TableUtils.merge(dive, {
                duration = config.dive.duration
            })
            settings.abilities.dive = dive
            
            -- Apply event modifications if events exist (must modify in place like original)
            dive.events = dive.events or {}
            log_message("Total dive events found: " .. tostring(#dive.events))
            
            for i, event in ipairs(dive.events) do
                -- Log original values before modification
                log_message("Event[" .. i .. "] BEFORE - damage:" .. tostring(event.damage_amount) .. ", instakill:" .. tostring(event.instakill))
                
                -- Directly modify each event like the original does
                event.can_be_blocked = config.dive.can_be_blocked
                event.instakill = config.dive.instakill
                event.damage_amount = config.dive.damage_amount
                
                -- Log modified values
                log_message("Event[" .. i .. "] AFTER - damage:" .. tostring(event.damage_amount) .. ", instakill:" .. tostring(event.instakill))
            end
        end
        
        -- Drainfield settings - MUST modify in-place like original (TableUtils.merge breaks references!)
        if settings and settings.abilities and settings.abilities.drainfield and config.drainfield then
            local df = settings.abilities.drainfield
            df.mode = config.drainfield.mode or df.mode
            df.damage_per_second = config.drainfield.damage_per_second or df.damage_per_second
            df.radius = config.drainfield.radius or df.radius
        end
        
        return orig(component, unit, context)
    end)

    -- TABLEUTILS VERSION: Appear hook with clean merge instead of 13+ manual assignments
    Mods.hook:set(MOD_NAME, "StateDeath.appear_enter", function(orig, component, unit, context)
        if config.disable_appear then
            context.state.time_to_exit = _G.GAME_TIME
            context.state.wanted_state_change = "disappear"
            log_message("disable_appear: forcing disappear for unit " .. tostring(unit))
            return
        end

        -- FIXED: Must modify settings in-place like original (TableUtils.merge breaks engine references!)
        if context.settings then
            local settings = context.settings
            settings.movespeed = config.movespeed or settings.movespeed
            settings.always_ignore_knockbacks = config.always_ignore_knockbacks or settings.always_ignore_knockbacks
            settings.refresh_target_time = config.refresh_target_time or settings.refresh_target_time
            settings.can_move_though_walls = config.can_move_through_walls or settings.can_move_though_walls
            
            settings.scale_info = settings.scale_info or {}
            settings.scale_info.scale = config.scale or settings.scale_info.scale
            settings.scale_info.variation = config.variation or settings.scale_info.variation
            
            settings.motion_info = settings.motion_info or {}
            settings.motion_info.mass = config.mass or settings.motion_info.mass
            settings.motion_info.movespeed_min = config.movespeed_min or settings.motion_info.movespeed_min
            settings.motion_info.movespeed_max = config.movespeed_max or settings.motion_info.movespeed_max
            settings.motion_info.acceleration = config.acceleration or settings.motion_info.acceleration
            settings.motion_info.constrained_by_ground = config.constrained_by_ground or settings.motion_info.constrained_by_ground
            
            log_message("Applied settings using in-place modification (engine-safe!)")
        end
        
        if config.timings and config.timings.appear then
            context.state.time_to_exit = _G.GAME_TIME + config.timings.appear
        end
        return orig(component, unit, context)
    end)

    -- Battle: set battle timing override if configured
    Mods.hook:set(MOD_NAME, "StateDeath.battle_enter", function(orig, component, unit, context)
        if config.timings and config.timings.battle then
            context.state.time_to_exit = _G.GAME_TIME + config.timings.battle
        end
        return orig(component, unit, context)
    end)

    -- Move update: ensure speed override is applied to wanted_velocity  
    Mods.hook:set(MOD_NAME, "StateDeath.move_update", function(orig, component, unit, context, dt)
        local result = orig(component, unit, context, dt)

        -- read the wanted_direction from state and apply configured speed
        local state = context.state
        -- Move update: reimplement StateDeath.move_update using our chosen speed to avoid conflicting wanted_velocity calls
        Mods.hook:set(MOD_NAME, "StateDeath.move_update", function(orig, component, unit, context, dt)
            local state = context.state

            if not state or not state.target_unit then
                return
            end

            -- Clear should_dive if target becomes invincible (e.g., starts jumping)
            if UnitPropertyAux.get_ref(state.target_unit, "invincible") then
                state.should_dive = false
            end

            local to_target = Unit.world_position(state.target_unit, 0) - Unit.world_position(unit, 0)
            local direction = Vector3.normalize(to_target)

            if state.wanted_direction == nil then
                state.wanted_direction = Vector3Aux.box(state.wanted_direction or {}, direction)
            end

            local wanted_direction = Vector3Aux.unbox(state.wanted_direction)

            wanted_direction = Vector3.lerp(wanted_direction, direction, 0.02)
            state.wanted_direction = Vector3Aux.box(state.wanted_direction, wanted_direction)

            local target_distance_sq = Vector3.length_squared(to_target)

            if target_distance_sq < 4 then
                --if UnitPropertyAux.get_ref(state.target_unit, "target_hidden") then
                if UnitPropertyAux.get_ref(state.target_unit, "target_hidden") or UnitPropertyAux.get_ref(state.target_unit, "invincible") then
                    return
                else
                    state.should_dive = true
                end
            end

            EntityAux.queue_command_master(unit, "rotation", "set_rotation_towards", wanted_direction)

            -- Choose speed: prefer unit's movespeed, then mod config, then fallback
            local settings = context.settings or {}
            local motion_info = settings.motion_info or {}
            local spd = settings.movespeed or config.movespeed or config.speed or 3.5

            if motion_info.movespeed_max and spd > motion_info.movespeed_max then
                spd = motion_info.movespeed_max
            end

            if motion_info.movespeed_min and spd < motion_info.movespeed_min then
                spd = motion_info.movespeed_min
            end

            EntityAux.call_master(unit, "motion", "wanted_velocity", wanted_direction * spd)
        end)
        return orig(component, unit, context)
    end)

    Mods.hook:set(MOD_NAME, "StateDeath.hide_enter", function(orig, component, unit, context)
        if config.timings and config.timings.hide then
            context.state.time_to_exit = _G.GAME_TIME + config.timings.hide
        end
        return orig(component, unit, context)
    end)

    log_message("TableUtils edition hooks installed successfully!")
end

local function on_death_state_loaded(...)
    -- Safe logging - logger might not be available yet
    local log = get_logger()
    if log then
        log:info("CallbackTriggered StateDeath.dive_enter")
        log:info("WaitingFor StateDeath.dive_enter")
    end

    if not Mods or not Mods.hook then
        if log then log:info("Mods.hook not available!") end
        return
    end

    local finalized = false
    local deferred_hook_name = MOD_NAME .. "_DeferredHook"

    Mods.hook:set(deferred_hook_name, "Game.update", function(orig, self, dt)
        if not finalized and type(_G.StateDeath) == "table" then
            finalized = true
            install_hooks()
            local log = get_logger()
            if log then log:info("TemporaryHookRemoved Game.update " .. deferred_hook_name) end
            Mods.hook:remove("Game.update", deferred_hook_name)
        end
        return orig(self, dt)
    end)
end

-- Register for all possible FileLoadCallbacks using C++ system
for _, key in ipairs(POSSIBLE_KEYS) do
    Mods.registerFileLoadCallback(key, on_death_state_loaded)
end