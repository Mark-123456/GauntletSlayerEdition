Debugging Lua in this mod

Quick steps:

1. Place `mobdebug.lua` where the game can `require` it (e.g., copy mobdebug.lua into `custom/` or `custom/framework/`).

2. Enable the debugger in `custom/config.ini` by setting `DebugEnabled=true`.

3. Start the Lua debug listener in your IDE. If you're using the "Lua Debug" extension by actboy168 in VS Code, create or use a launch configuration that attaches on port 8172.

4. Launch the game (or use the workspace task that copies mod files then launches the game). The framework will attempt to connect to the debugger if the flag is enabled.

5. When finished debugging, set `DebugEnabled=false` and restart the game to avoid any debug overhead.

Notes and tips:
- If `require("mobdebug")` fails, check that the file is in a folder listed in Lua's package.path. Placing `mobdebug.lua` in `custom/` is a simple workaround.
- The bootstrap reads `custom/config.ini` for `DebugEnabled`; accepted values are `true`, `yes`, or `1` (case-insensitive).
- Be careful to not leave the debugger enabled in released builds; use the config flag to toggle it.
