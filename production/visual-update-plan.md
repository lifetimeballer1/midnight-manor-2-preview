# Visual Update Plan — "Publishable Polish" (2026-12-09)

Goal: make the game look and move like a game that could ship, **without
changing its identity**. Add depth and finish, not brightness or a new style.

Sources: `art-bible` + `perf-profile` skills, art-director and
performance-analyst assessments (2026-12-09), the polish ledger's recorded
frame rates, and `docs/engine-reference/godot/` for version claims.

## Identity constraints (do not change)

- Low-key dusk palette; no "mobile daylight" brightening.
- Orthogonal manor-centric framing; chunky stylized proportions.
- Tier value ramp (roof 0.18→0.75) and gold-only-from-T4 restraint.
- HUD metrics: 72px top bar, 76px rail, 44px minimum hits, 24px margins.
- Nature-only scatter; haunted-outsiders tone.
- Art remains sourced from the user's `Game Assets.blend` (read-only).

## Acceptance target

The user tests on their **phone** (browser web build, portrait). Phone
Safari performance is the acceptance target for every visual effect and
motion change; desktop/headless numbers are supporting evidence only.

## Baseline (measured before this plan)

- Polish ledger records **28–29 FPS on integrated GPU at 390×844** and
  **11.3 FPS in web export** on the test machine. These are the numbers to
  beat; any new effect must be measured against them.
- No draw-call or memory budget is set in `project.yaml`.
- Static analysis (perf analyst) found five smoothness risks, led by the
  full-view teardown/rebuild of every building whenever `sim.revision`
  changes (ruins during raids bump it mid-combat), a per-frame supply-cart
  update, 20 Hz actor updates and 10–20 Hz details updates that rescan all
  buildings, and per-hit node/tween churn despite an existing burst pool.

## Workstream 0 — Measure and set budgets (gate for everything else)

1. Enable the existing spike logger (`village_game.gd` ~4173-4193) and
   instrument `_rebuild_buildings` duration.
2. Profile the Web export on the reference phone and desktop: starter
   village, dense mid-game village, active raid, 2-claim frontier
   (`test_frontier_stress` fixture), night+rain, battery-saver on.
3. Record p50/p95/p99/max frame time, draw calls, node/orphan counts,
   static+peak memory, 10-minute soak growth.
4. Propose and commit budgets in `project.yaml` (`performance.*`), pending
   technical-director sign-off:
   - p95 ≤ 16.6 ms, p99 ≤ 25 ms, max ≤ 50 ms, no non-loading frame > 33 ms
   - flat node and memory counts across raid waves
   - draw-call limit and memory ceiling set from the first measurement.

**Gate:** the baseline table is written to `production/polish/` before any
visual effect is added.

## Workstream 1 — Smoothness fixes (do first, each S–M)

Ordered by impact/risk from the perf analysis; every change must keep all
28 suites green and the campaign-probe 900s signature unchanged.

1. **Incremental building view (M).** Reuse roots keyed by building id;
   rebuild only on type/tier/death change; share static meshes/materials;
   budget one building per frame. Risk: medium (stale-view bugs) → run
   `test_game_scene`, `test_update2_scene`, `test_combat_vfx`.
2. **Throttle the supply cart (S).** 4 Hz, cached hall, cache nearest
   region on `territory_revision`; move behind the paused/hidden early-out.
3. **Actor update (M).** Cache animation-name sets per asset, reuse the
   presence dictionary, pool actor models instead of `queue_free` churn.
4. **Details update (S).** Dirty-set driven, 5 Hz except gate lerp.
5. **Hit effects (S).** Route sparks/labels through `BurstPool`.

**Gate:** re-measure; Workstream 0 budgets met or better before adding
visuals. Record before/after in the same report.

## Workstream 2 — Motion and feel (S–M each)

Characters:
- Velocity-based movement with ~0.2s accel/decel, lerped turn-to-face.
- Idle↔walk animation crossfade (currently hard clip switching), stride
  matched to speed.
- Footstep bob, sticky shadow blob, hover rim instead of flat colour swap.
- Soft ripple click marker; path offsets so villagers do not overlap.

Buildings:
- Placement ghost: warm valid / desaturated invalid tint, eased snap.
- Construction staged reveal (foundation → walls → roof) with dust puffs.
- Tier-up settle bounce + gold-trim sweep.
- Camera follows envelope expansion with ~0.35s easing (never a jump).

Camera: smooth-damped pan/zoom/rotate, zoom-to-cursor, subtle idle sway.

**Gate:** play-feel check by the user on the live preview; input latency must
not regress (animations are validation-only, no gameplay change).

## Workstream 3 — Visual depth (H impact; only after 1 is green)

Each item is added **one at a time, measured, kept or reverted**:

1. **Lighting re-balance (M):** warm manor key, cool moon fill, rim on the
   manor, lower flat ambient.
2. **Post stack (S–M):** low-threshold glow, soft vignette, cool-shadow /
   warm-highlight grade. Compatibility notes: glow is a real 4.7 feature
   (reworked in 4.6: it now processes before tonemapping), but each effect
   must be verified on the Compatibility renderer in a throwaway scene
   before adoption; SSAO is a Forward+ feature and is very likely
   unavailable here (the pinned reference does not confirm it).
3. **Building silhouettes (M):** varied roof pitch, eaves, dormers,
   chimneys so building roles read at a glance.
4. **Material library (M):** shared roughness variation, subtle edge wear,
   wood/stone grain via few shared materials.
5. **UI type hierarchy (S–M):** display serif for headings, tabular
   numerals kept, consistent icon weight.
6. **Atmosphere (S each):** window god-rays, fireflies pooling near lamps,
   wet-ground sheen in rain.

**Shaders:** no shader pack. Write 3–5 purpose-built `.gdshader` files
(wind sway, window glow, water ripple, fog vignette) that match the palette
and Compatibility renderer. A pack is re-evaluated only after this update,
with GL-Compatibility support, a phone profile, and a license check.

**Gate per item:** phone profile within Workstream 0 budgets; screenshot
before/after; identity checklist above unchanged.

## Status (2026-12-09)

- Workstream 0: harness done (`tests/benchmark_village.gd`); phone/web
  measurement still OPEN (user tests on phone).
- Workstream 1: DONE. Incremental building view (~110 ms at 46 buildings →
  2.4–3.5 ms at 149), throttled supply cart, actor caching. 28/28 suites.
- Workstream 2: DONE so far: tier-up settle bounce, ghost palette +
  breathing, tap ripple, eased per-frame camera follow, idle spread +
  walk gait bob. Remaining feel items (hover rim, eased placement snap)
  wait for phone review.
- Workstream 3: night lighting rebalance + restrained glow (mid mips,
  battery-saver off) shipped. Glow cost on the phone must be A/B'd before
  tuning further. Building silhouettes, material library, UI typography
  and extra atmosphere are paused pending phone screenshots: they are
  visual judgement calls, not verifiable headless.

## Sequencing

`0 (measure)` → `1 (smoothness)` → `2 (motion) ` → `3 (visuals, one item at
a time)` → final full-suite run + Web export + preview push.

Stories will be authored from this plan with `@create-stories`; each
workstream item becomes one story with its own acceptance criteria.

## Explicit scope guard

No new gameplay systems, no new save fields, no balance changes. This is
presentation and performance only. The RC gate list in
`production/rc-evidence-plan.md` stays authoritative: this update does not
by itself close G3/G5/G6/G8, though Workstreams 0–1 produce exactly the
hardware numbers G6 needs.
