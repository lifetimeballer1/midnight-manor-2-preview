# Internal Changelog: 1.0.0-rc1
Date: 2026-12-09
Sprint(s): Studio formation → Phase 3 RC certification (2026-12-08/09)
Commits: 18 (91c3ed9..bbea72d), plus the initial studio import commit 91c3ed9

## New Features
- **Opening defense missions** — two new Act I quests (`first-spears`,
  `hold-the-first-night`) reordered the opening into build → assign → beds →
  defend; the latter summons its scripted first-horn raid when current.
  - Commits: 91c3ed9
  - Design doc: `production/phase1-stories.md`
- **Subsistence forecast** — `VillageNeeds.forecast()` and
  `Sim.unstaffed_workplaces()`, shown through a shared `VillageHud` view model
  on the People panel and Build catalog header.
  - Commits: 91c3ed9, 16b7b36
- **Effective frontier supply readout** — `supply_state` / `supply_readout`
  show supply state × threat multiplier, paved roads and actual yield per
  minute in the frontier details and Manor view; the payout tick uses the same
  derived value.
  - Commits: 91c3ed9, 16b7b36

## Improvements
- **Save reliability evidence** — dedicated `test_save_migration.gd` (42
  checks) and a real-save migration script (37 checks) covering v1–v5,
  corrupt-payload atomicity, backup rotation and restore fallback.
  - Commits: 91c3ed9, bbea72d
- **Export hygiene** — both presets exclude disabled dev-tool add-ons and
  non-game docs/tests; Web `.pck` reduced 25.6 MB → 19.3 MB; no MCP/DebugMenu
  autoloads in the packed config. ADR-0005 accepted.
  - Commits: 9c26aa6, bbea72d
- **Campaign probe** — per-pass snapshot cache (equivalence-verified), opt-in
  develop-outpost mode, 46/46 completion evidence on current data.
  - Commits: a562d3a, f8316e0, e8f8a45

## Bug Fixes
- **Windows export include filter** — the merged Windows preset initially
  had `include_filter=""`, so runtime `data/*.json` would not ship; caught by
  `test_overhaul_foundation` (9 failures), fixed to `*.json`, re-verified
  PASS 99/99.
  - Commits: 91c3ed9 (Phase 0 addendum in `production/baseline-2026-12-08.md`)
- **HUD name collision** — `hud` Label vs the new view model caused a parse
  error in `village_game.gd`; caught by `test_combat_vfx`, renamed to
  `hud_model` before the full run.
  - Commits: 16b7b36

## Balance Changes
- Opening quest order and two added defense objectives; no numeric combat or
  economy values changed. Design intent: teach staffing and defense before
  the first Horn wave.

## Technical Debt / Refactoring
- Extracted `FrontierEconomy`, `SaveState` and `VillageHud` collaborators from
  `village_sim.gd` / `village_game.gd` via behavior-preserving delegates;
  28/28 suites and the 900s campaign signature unchanged.
  - Commits: 16b7b36
- Tooling plugins `debug_menu`, `funplay_mcp`, `godot_mcp` disabled by default
  in `project.godot`; Windows export templates installed and export verified.
  - Commits: 9c26aa6, bbea72d

## Miscellaneous
- Studio framework vendored/adapted for OpenCode, Godot 4.7.2 pinned, game
  imported from `update/living-frontier` (`70d236b`), merged to preview `main`
  preserving both histories, pushed to `studio/phase1`.
  - Commits: 91c3ed9, 18bd29d, 8b01a09
- Phase 2/3 ADRs, RC evidence plan and checklists authored (planning only).
  - Commits: 246bc0e, 1412843, 9d8c563, 72f1d1e, bbea72d

## Known Issues
- G3 human pillar test explicitly deferred by the user; visual check only.
- G5 Safari/iPhone certification and G6 hardware stress not performed.
- G8 license texts missing for four add-ons; art redistribution terms and
  balance/art review unconfirmed.
- VFX tree-exit resets `Engine.time_scale` to 1.0, losing a non-1.0 baseline.
- Windows exported executable boot not run (would touch the real save).

## Metrics
- Total commits in range: 18 (+1 import commit)
- Files changed: 2,832 at first import; subsequent deltas small
- Lines added/removed: not meaningfully comparable across the unrelated-history merge
- Commits without task reference: 18
