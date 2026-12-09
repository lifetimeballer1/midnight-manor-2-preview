# G7 — Export autoload inspection (2026-12-09): **FAIL**

## Method
1. Clean working tree at commit `9d8c563` (no editor session running against
   this checkout).
2. `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" build/web/index.html`
   → clean export, `index.pck` 25,610,684 bytes.
3. Binary inspection of `index.pck`: located the packed `ECFG` project-config
   block and read its key/value pairs directly (addon scripts and tests are
   also packed via `export_filter="all_resources"`, so string presence alone
   was not treated as proof of autoload status).

## Actual result
The packed project config lists these autoload keys:

- `autoload/DevGuard` → `*res://scripts/dev_guard.gd`
- `autoload/VFX` → `*uid://ecyiymmaj3jv`
- `autoload/EnvVFX` → `*uid://qomyut16hnoi`
- `autoload/DebugMenu` → `*uid://cggqb75a8w8r`
- `autoload/MCPScreenshot` → `*res://addons/godot_mcp/mcp_screenshot_service.gd`
- `autoload/MCPInputService` → `*res://addons/godot_mcp/mcp_input_service.gd`
- `autoload/MCPGameInspector` → `*res://addons/godot_mcp/mcp_game_inspector_service.gd`

The on-disk `project.godot` still lists only the first three, but the headless
export process loads the six enabled editor plugins, which inject the other
four into live `ProjectSettings` before packing. Therefore the ADR-0005
"clean CI export has no MCP/debug autoloads" expectation is **false** as the
project is configured today. This validates the reviewers' warning.

## Consequence for RC
G7 is a blocker: a release build ships debug/MCP runtime autoloads. It does
not prove they are exploitable in the browser build, but it violates the
tooling decision's requirement and must be resolved or explicitly waived.

## Proposed fix (needs user approval — no mutation made)
Disable the three tooling plugins in `project.godot`
`[editor_plugins] enabled` before the final export:
`debug_menu`, `funplay_mcp`, `godot_mcp`. Keep `asset_placer`,
`manor_studio`, `vfx_library` (they do not inject the four keys above;
`vfx_library`'s VFX/EnvVFX are intentional game autoloads).
Then re-run the export inspection and require only DevGuard/VFX/EnvVFX.

Trade-off: disabling those plugins removes in-editor debug/MCP tooling from
this checkout until re-enabled. An alternative is an export-time script that
temporarily rewrites `project.godot` and restores it after packing; that is
more fragile and was not chosen. If the user wants to keep the tooling active
and accept shipping the autoloads, record an explicit waiver here and mark
ADR-0005 superseded for that point.
