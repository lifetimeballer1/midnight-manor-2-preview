# G4 — Real save migration (2026-12-09): PASS (with caveat)

## Evidence
- Source: the actual player save at
  `%APPDATA%\Godot\app_userdata\Midnight Manor II\village-v1.json`
  (31,190 bytes, written 2026-12-07, version 5, 67 buildings, 38 units,
  16 completed quests, 12,376 Wood).
- Method: `tests/g4_real_save_migration.gd` (headless Godot 4.7.2) read that
  file, derived v4/v3/v2/v1 payloads by removing the sections that did not
  exist in those eras, loaded each through the shipped `load_game()`, then
  saved/reloaded through the shipped `save_game()` to a scratch `user://`
  path. The original file bytes were compared before and after: unchanged.
- Result: `G4_REAL_SAVE PASS checks=37 versions=[4,3,2,1]` (exit 0).
  Every era migrated to v5, preserved building/unit/quest counts and all
  resources (v1/v2 start Stone at zero as designed), and round-tripped
  through disk. Command:
  `godot --headless --path . --script res://tests/g4_real_save_migration.gd -- --real-save=<absolute path>`

## Caveat (do not overstate)
No historical v1–v4 save file from an older installed build was available.
The legacy payloads were **derived from a real v5 player save**, not captured
from an older game version. This is stronger than synthetic fixtures but is
not proof that an authentic 2024/2025 save with era-specific quirks loads.
If the user still has an old save, re-run the same script against it to close
the caveat completely.
