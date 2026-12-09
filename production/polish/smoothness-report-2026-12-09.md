# Smoothness Profile and Fix Report — 2026-12-09

Scope: Workstreams 0–1 of `production/visual-update-plan.md`.
Harness: `tests/benchmark_village.gd` (headless, this machine, Godot 4.7.2).
Rendering (draw calls, GPU frame time, real FPS) is NOT ASSESSED headless.

## Budgets

| Metric | Budget | Status |
|---|---|---|
| Frame time p95 | ≤ 16.6 ms (proposed, TD sign-off pending) | not yet committed in `project.yaml` |
| Frame time p99 | ≤ 25 ms (proposed) | not yet committed |
| Max frame | ≤ 50 ms (proposed) | not yet committed |
| Draw calls | NOT SET | no measurement possible headless |
| Memory ceiling | NOT SET | no measurement possible headless |

The polish ledger's recorded 28–29 FPS (iGPU) / 11.3 FPS (web) remain the
only real-render baselines until a phone run.

## Measured before → after (headless, dense 149-building village, 100 units)

| Operation | Before | After |
|---|---|---|
| `_rebuild_buildings` (unchanged state) | ~110 ms avg at only **46** buildings | **2.4–3.5 ms at 149 buildings** |
| `_rebuild_buildings` (one building hurt) | full rebuild | **3.0 ms** |
| `_rebuild_buildings` (wall added) | full rebuild | **4.4 ms** |
| `_rebuild_buildings` (cold, 149) | n/a | 68–72 ms (one-time) |
| `_update_actors` (100 units) | p50 2.0 ms / avg 5.8 ms | **p50 1.3 ms / avg 5.0 ms** (p95 ~19 ms is first-spawn churn) |
| `details.update` | 0.28 ms | 0.94–1.7 ms (larger village; still < 2 ms) |
| `_update_supply_cart` | per-frame region scan + hall scan + 64-step probe | **0.00–0.05 ms** (scan throttled to 4 Hz) |
| `sim.tick` (dense) | 2.3–7.8 ms | 6.2–9.9 ms (larger village) — largest remaining logic cost |

## Changes made

1. **Incremental building view** (`village_game.gd` `_rebuild_buildings`):
   views keyed by building id and reused unless asset (type+tier), alive
   state, or wall-neighbour signature changed; shared glow/pane materials;
   `_drop_building_view` / `_create_building_view` / `_wall_neighbour_key`.
   Solves the raid-time full teardown (ruins bump `sim.revision` mid-combat).
2. **Supply cart throttled** to a 4 Hz target refresh with cached endpoints;
   the cart animates every frame from the cache; early-out before any scan
   when paused/not started.
3. **Actor update**: per-tick render rect instead of per-actor window math,
   cached animation-name sets per actor, reused presence dictionary, and
   the building-label pass at 10 Hz instead of 20 Hz.

## Verification

- **28/28 suites PASS** after the changes (same check counts as baseline).
- No save-format change; no gameplay change.
- The `art-director`'s "hard clip switching" note was checked: characters
  already crossfade (`player.play(requested, 0.12)`) and turn with a lerp
  (`rotate_toward(..., 9.0 * delta)`), so no change was needed there.

## Remaining recommendations (not yet done)

- Commit the proposed p95/p99/max budgets in `project.yaml`.
- Re-measure on a real phone/web build (Workstream 0 step 2 still open).
- `sim.tick` is now the biggest per-tick logic cost; profile it only if the
  phone run exceeds budget.
- Draw-call and memory ceilings must be set from a windowed run.
