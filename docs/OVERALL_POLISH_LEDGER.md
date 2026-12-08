# Overall Polish Ledger (2026-12-07)

Severity: S1 crash/data loss · S2 broken flow · S3 visible glitch/clarity · S4 nicety

Environment: Godot 4.7.2, Intel iGPU, 390x844 logical viewport. No real-device
run was possible in this pass; Safari/iPhone remains unverified.

| id | severity | area | evidence | status |
|---|---|---|---|---|
| P1 | S2 | performance | Clean standalone run (`--print-fps`, 390x844): **28-29 FPS / ~35 mspf**. Editor-run instance with MCP harness: 18-26 FPS, `TIME_PROCESS` 42-62 ms. Sim tick ≈15 ms (pause A/B), character animations ≈3.5 ms (all AnimationPlayers off), music ≈2 ms. Shadow casting off on 1,216 meshes cut draw calls 1,364 → 787 but gained only ~2 FPS, so draw calls are not the bottleneck. | measured; no single hot spot — needs profiling on a phone. Deferred. |
| P2 | S2 | build hygiene | `export_presets.cfg` has `export_filter="all_resources"` and an empty `exclude_filter`; `.github/workflows/web.yml` exports as-is; `project.godot` unconditionally autoloads `MCPScreenshot`, `MCPInputService`, `MCPGameInspector` and `DebugMenu`. The published web build therefore carries editor/debug tooling (per-frame work, debug menu, local socket probes). | fix applied: `scripts/dev_guard.gd` frees them in export templates only |
| L1 | S3 | shutdown diagnostics | `test_game_scene` reports 12-14 leaked `AudioStreamWAV` / `AudioStreamPlaybackWAV` instances plus orphan `SFX`/`Music` StringNames at exit. Stopping every player and clearing its stream on `_exit_tree` did not reduce the count (12 → 14, within the documented 10-16 noise): the playbacks are held by the audio server at shutdown. | investigated; cleanup reverted as unproven. Engine-level diagnostic, deferred. |
| W1 | S3 | web build | Exported Web build boots in Chromium: Godot 4.7.2, WebGL 2.0, single-threaded, no console errors, and the console prints `[DevGuard] freed editor-only autoloads in export build` (P2 verified in a real export). rAF timing at 1000x700 CSS / 3000x2100 backing: **11.3 FPS avg, p95 133 ms**. The browser exposes no viewport/DPR emulation and synthetic pointer events do not drive the Godot canvas, so interaction cannot be automated here. | measured; interaction and real phone untested |
| F1 | verified | flows | Title screen → Enter/Continue Village; More panels People, Chronicle, Chart, Frontier, Last Defense; Raid 62 (Ember Legion) observed to resolution; touch press/release path drives real buttons. No functional errors surfaced. | ok |
| U1 | retracted | UI | Frontier zoom controls measured 17-31 px wide (<44 px). Re-measured after layout: 44x44 with `custom_minimum_size` honoured and the HBox 330 px wide. The first reading was taken mid-layout. | not a bug |
| R1 | retracted | input | MCP `simulate_mouse_click` at logical coordinates missed the button; direct `InputEventScreenTouch` with window-space coordinates worked. The viewport applies the stretch transform to injected events. | tooling quirk, not a game bug |

## Notes

- The More menu at 390x844 is scrollable (`max_scroll` 73); Village Life sits
  below the fold, which is expected for a long menu.
- The in-editor MCP instance runs slower than the clean standalone game because
  the dev services process every frame inside it. Use `--print-fps` standalone
  runs for performance claims.
- No balance changes were made: balance feel cannot be verified without real
  play-testing.

## Verification

Full regression after the P2 guard was added (editor-binary headless runs):

| gate | result |
|---|---|
| 26 GDScript suites | **1,377 checks, 0 failures** |
| ArtCheck | 310 assets, 0 failures (run earlier this session) |
| `pytest` | 4 passed |
| `verify_assets.py` | 310 assets, 0 failures |

The `TEMPLATE=false EDITOR=true` feature check confirms `DevGuard` is a no-op in
editor and headless test runs. Its exported-build branch cannot be executed
here because this machine has no web export templates installed.

## Campaign completion pass (2026-12-07)

Goal: a fresh save can finish all ten acts. The seeded campaign probe
(`tests/campaign_probe.gd`) is the reachability harness; every gate below was
found by it and fixed in game code, not in the bot.

- **Act III plate gate.** Bastion (15 plate) + Oathstone (6 plate) were
  unaffordable: the only pre-Act-VI plate sources were those quests' own
  rewards. Won raids now pay plate salvage (`2 + wave/5`). See
  `docs/BALANCE_ACT3_REPORT.md`.
- **Hold-out objective.** `seconds_held` reset every raid, so the 240 s
  target punished strong defenses. It now accumulates across raids, target
  60 s, and `defend_for_time` quests summon their story raid on demand.
- **Exploration soft-lock.** An empty return `_exit()` (new building on the
  old exit tile) stranded a scout party in `return_travel` forever, blocking
  all frontier expeditions and Act IV. Falls back to the original route.
- **Act V market.** Removed 60 frostwood from the Wild Market cost;
  Frostgrove (the only frostwood producer) unlocks in Act VI.
- **Audio exit hygiene.** Game and music nodes stop all players in
  `_exit_tree`. Headless fixtures still report ~12 leaked
  AudioStreamWAV/PlaybackWAV instances at exit; stop/free does not change
  the count, so this is treated as a dummy-driver artifact, not a leak in
  game references.

Seeded probe act openings (sim seconds): II 69, III 401, IV 1330, V 1669,
VI 1708, VII 3075, VIII 3075, IX 3630, X 10443 - **all 44 quests complete**
in a 10800 s budget. Completing Act X sets endless mode
(`chronicle.endless`) with a closing banner; the sandbox continues.
Act IX is the long pole for the bot (Pale Coast securing after the
claiming chain); a human scouts it directly.

Full regression after this pass: 26 GDScript suites, **1,380 checks,
0 failures**; ArtCheck 310 assets pass; `pytest` 4 passed;
`verify_assets.py` 310 assets pass.
