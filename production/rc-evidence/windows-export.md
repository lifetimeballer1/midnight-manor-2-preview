# G9 — Windows export (2026-12-09): PASS

- Downloaded Godot 4.7.2 export templates
  (`Godot_v4.7.2-stable_export_templates.tpz`, 1,281,349,702 bytes) and
  installed the x86_64 Windows debug/release templates plus debug console
  wrapper into `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
- Ran `project.yaml` `commands.build` equivalent:
  `Godot_v4.7.2-stable_win64_console.exe --headless --export-debug "Windows Desktop"`
  → **exit 0**.
- Output: `Midnight Manor II.exe` (103,035,904 bytes), `.console.exe`
  (50,176), `.pck` (19,281,108). The `.pck` uses the same G8 license filter
  as Web (no MCP/debug add-ons, no docs/tests/studio files).
- `project.yaml` note about missing Windows templates updated.
- Not run: the exported executable itself (it would touch the real
  `user://village-v1.json` save). Boot verification on Windows remains a
  manual user check if desired.
