# Phase 1 Stories — Freeze + Prove Frontier (2026-12-08)

Direction: freeze new systems/save fields until the pillar test passes
(`production/project-stage-report.md`). These stories are the design moves
from the game-designer assessment, sequenced. Each ships only with its
verification set green; none may use demo/staged state as evidence.

## Story 1 — Scaffold the opening into the first Horn wave

Status: **implemented 2026-12-08 (data-only + fixture updates)** — two new
Act I missions inserted in teaching order (`first-spears`: recruit a second
Warrior; `hold-the-first-night`: survive a raid, which summons its scripted
first-horn raid when current), Act I reordered build → assign → beds →
defend. `data/quests.json` now 46 missions. Fixtures in `test_chronicle`
(224 checks) and `test_village` (106) updated to drive the new objectives
and stand down the summoned scripted raid (construction pauses under a
warning). Full re-run: **28/28 suites PASS**. Caveats: v1/v2-era saves
re-derive Act I on migration and will see the two new missions as opening
content (by design); campaign probe must be re-run against the new data
(budget raised to 14400s recommended — Act II now waits for the first
survived raid). Human playfeel check remains part of the pillar test.

Problem: 9 starting buildings + full stockpile remove the scarcity that
teaches build → staff → defend; first wave at 300 active seconds arrives
after quiet minutes with no stakes.

Build: stage the existing Village Path early quests into an explicit
opening chain — close a wall gap → staff one defender → hold a food
reserve → horn warning → survive first wave. No new systems; sequence
and teach with existing quests/objectives where possible.

Acceptance:
- Fresh save: objectives appear in order, each completable with starting
  resources and the starting map; no soft-lock (probe + suites green).
- `tests/test_chronicle.gd`, `test_village.gd`, `test_workers_defense.gd`,
  `test_village_needs.gd` PASS; campaign probe reaches Act IV unaided.
- Human check (later): time-to-first-staffed-defence and unassisted
  first-wave survival observed in the pillar-test playthrough.

## Story 2 — Staffing & subsistence forecast on spend decisions

Status: **implemented 2026-12-08 (both panels)** — `VillageNeeds.forecast()`
(derived, unpersisted) + `Sim.unstaffed_workplaces()`, shown via one shared
`_forecast_text()` helper in the People panel and the Build catalog header
("Next meal -N Food in M:SS · X free beds · Y unstaffed").
`test_village_needs` PASS (41 checks, incl. 12 forecast checks),
`test_game_scene` + `test_update2_scene` PASS. Per-card build captions
unchanged (panel-level forecast covers the decision).

Problem: needs/morale consequences are invisible at the moment of
spending, so shortage spirals are discovered, not chosen.

Build: on build and hire cards (existing UI surfaces only), show:
next meal demand (population × 5 Food / 3 active min), free beds,
unstaffed workplace count, and expected morale/productivity direction.
Read-only forecast from current sim state; no new mechanics.

Acceptance:
- Forecast numbers match sim state at render time (village needs suite
  fixtures: population, beds, food consumption cadence).
- `tests/test_village_needs.gd`, `test_update2_scene.gd`, `test_game_scene.gd`
  PASS; no save-format change (forecast is derived, never persisted).

## Story 3 — Frontier consequences visible at the manor

Status: **implemented 2026-12-08** — `Sim.supply_readout()` (state,
multiplier incl. threat halving, paved count, effective yield/min) is now
the single source used by both the payout tick and the UI. Frontier
details show effective (not nominal) outpost yield + supply ×mult + paved
roads; the Manor view lists every developed outpost's supply state.
Suites: `test_supply_lines` PASS (21 checks incl. 7 readout), conflict /
map / outposts PASS.

Problem: supply CONNECTED/STRAINED/CUT OFF, threat ≥70 yield halving and
the single cart are abstract map percentages; players bank trickle income
instead of patrolling/paving.

Build: surface per-developed-region supply status + threat band in the
manor-facing UI (existing frontier/supply readouts), with the yield
multiplier applied shown next to the trickle amount. No new systems.

Acceptance:
- Displayed status/multiplier match `village_sim` supply computation for
  CONNECTED, STRAINED and CUT OFF fixtures.
- `tests/test_supply_lines.gd`, `test_frontier_conflict.gd`,
  `test_region_outposts.gd`, `test_frontier_map.gd` PASS.

## Pillar test protocol (gate for Phase 2)

Earned playthrough, unmodified resources, fresh save, **no demo flags**
(no `--map-demo`/`--scout-demo`/`--claim-demo`), no save editing.
Unaided player must: scout an unseen region → secure it → claim an
adjacent parcel → notice yield halve when CUT OFF or threat ≥70 →
choose patrol vs develop. Evidence: timestamped screenshots/notes per
step; pass = player can say *why the road mattered* unprompted.
Bot substitute for scheduling only: `tests/campaign_probe.gd`
(`--seconds=10800`, seeded) — reachability evidence, not the pillar pass.
