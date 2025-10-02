# Gauntlet Slayer Edition — Mod Collection

This repository collects local mod files for Gauntlet (Slayer Edition). It contains custom scripts, framework helpers, and small feature mods designed to be copied into the game's `custom/` folder.

## Contents
- `custom/` — mod files that get installed into the game's `custom` folder. Subfolders contain individual mods and framework support.
- `custom/framework/` — shared Lua helper libraries used by the mods (bootstrap, require shim, event bus, etc.).
- `custom/functions/` — individual mod packages. Each mod typically contains a `script.lua` or similar entry point.
- `logs/` — runtime logs produced by the framework during development.

## Installation (for testing locally)
1. Copy the `custom/` folder into your Gauntlet installation: `C:\Program Files (x86)\Steam\steamapps\common\Gauntlet\custom\`.
2. Start the game. The framework supports hot-reload and will log to `custom/logs/` while developing.

There is a VSCode task in this workspace to copy files automatically (see `.vscode/tasks.json`) — run the "Copy Mod Files" task.

## Development notes
- Edit Lua files under `custom/` and test by launching the game. The framework attempts to be hot-reload friendly.
- Keep sensitive or environment-specific settings out of version control (for example `custom/config.ini` is included in `.gitignore`).

## Contributing
- Add clearly named subfolders under `custom/functions/` for new mods.
- Follow existing mod conventions for entry point names (`script.lua`, `script_main.lua`, etc.).

## Troubleshooting
- If the game crashes after installing, check `custom/logs/file.log` and `custom/logs/debug.log` for stack traces.
- Ensure any binary assets are handled with Git LFS if they exceed GitHub size limits.

## License
This repository mirrors local mod files. Add a `LICENSE` file if you want to publish these mods publicly.

---
Generated README for the local Gauntlet mod workspace.
