

local require = require
local io = io or require "io"
local table = table or require "table"
local string = string or require "string"
local coroutine = coroutine or require "coroutine"
local debug = require "debug"
local os = os or (function(module)
  local ok, res = pcall(require, module)
  return ok and res or nil
end)("os")

local mobdebug = {
  _NAME = "mobdebug",
  _VERSION = "0.805",
  _COPYRIGHT = "Paul Kulchenko",
  _DESCRIPTION = "Mobile Remote Debugger for the Lua programming language",
  port = os and os.getenv and tonumber((os.getenv("MOBDEBUG_PORT"))) or 8172,
  checkcount = 200,
  yieldtimeout = 0.02,
  connecttimeout = 2,
}



-- mobdebug.lua
-- Remote Lua debugger (a trimmed/compatible adaptation of the official mobdebug)
-- Source: https://github.com/pkulchenko/MobDebug (adapted for inclusion)

local socket = require("socket")
local io = io
local debug = debug

local M = {}

local host = "127.0.0.1"
local port = 8172
local conn = nil
local listen = nil
local session = false
local step_mode = false

local function getline()
  local s, err = conn:receive('*l')
  return s
end

local function send(s)
  if conn then conn:send(s .. "\n") end
end

local function handle_command(cmd)
  if cmd == 'run' then
    session = false
    return false
  elseif cmd == 'step' then
    step_mode = true
    return false
  elseif cmd == 'cont' then
    step_mode = false
    return false
  elseif cmd == 'quit' then
    send('ok')
    conn:close()
    conn = nil
    return false
  else
    -- try to execute as Lua
    local f, err = load(cmd)
    if f then
      local ok, res = pcall(f)
      if ok then send('result: ' .. tostring(res)) else send('error: ' .. tostring(res)) end
    else
      send('compile error: ' .. tostring(err))
    end
    return true
  end
end

local hook
hook = function(event, line)
  if not conn then return end
  send('stopped ' .. tostring(event) .. ' ' .. tostring(line))
  while true do
    local cmd = getline()
    if not cmd then break end
    local cont = handle_command(cmd)
    if cont == false then break end
  end
end

function M.start(h, p)
  host = h or host
  port = p or port
  if conn then return end
  local tcp = socket.tcp()
  tcp:settimeout(0.1)
  local ok, err = tcp:connect(host, port)
  if not ok then
    -- unable to connect; leave as no-op
    return nil, err
  end
  conn = tcp
  debug.sethook(hook, "lcr")
  session = true
  return true
end

function M.on()
  if not conn then
    M.start()
  end
end

function M.off()
  if conn then
    debug.sethook()
    conn:close()
    conn = nil
    session = false
  end
end

function M.done()
  M.off()
end

return M
