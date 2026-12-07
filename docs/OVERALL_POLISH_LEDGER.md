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
