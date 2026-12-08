# Session State — Midnight Manor II

_Last checkpoint: 2026-12-08 (current game imported; forward brainstorm)._

## Where we are

- **Checkpoint commit (2026-12-08, user-approved):** studio framework +
  imported game + Phase 1 work committed as the repo's first commit;
  hash is in `git log` (this file's commit). Pillar run pending (user).


- Studio formed in this repo from Claude-Code-Game-Studios 1.3.0, adapted
  for OpenCode (`.opencode/GAME_STUDIOS.md` has the full map).
- **Current game imported 2026-12-08** from `midnight-manor-2-preview`
  branch `update/living-frontier` (`70d236b`): scenes, scripts, art, data,
  addons, tests, docs. Native `.git`/`.godot` caches and build output were
  not copied; this repo's git history starts here. Studio overlay
  (`.opencode/`, `.claude/`, `project.yaml`) is the new copy and was kept.
- Engine pinned: **Godot 4.7.2 / GDScript / Compatibility / Jolt**,
  Windows + Web targets. Game rules merged into `AGENTS.md`.
- Known state per `README.md`: Living Village + Living Frontier Phases
  1–10 implemented locally; NOT release-certified (campaign playthrough,
  balance/art polish, real Safari/phone perf, browser export validation
  still open).

## Next step in flight

- Forward brainstorm DONE 2026-12-08: five agents (creative, technical,
  producer, game-designer, qa-lead) + `brainstorm`/`project-stage-detect`/
  `adopt`/`start` skills. Full synthesis in
  `production/project-stage-report.md`. Stage detected: **late Production /
  pre-release stabilization** (template artifacts absent; game docs live in
  `docs/`). Recommendation: **freeze, baseline the full suite set, prove the
  frontier loop in an earned playthrough, then harden seams and certify an
  RC** — no new systems until the pillar test passes.
- Import verification so far: editor import clean (UID cache rebuilt),
  `test_smoke` PASS, `test_village` PASS (106), `test_territory_state`
  PASS (76), `verify_assets.py` PASS (310). Full `AGENTS.md` suite set not
  yet run in this repo.
- **Decision (user, 2026-12-08): freeze + prove frontier.** No new systems
  or persisted save fields until the Phase 0 baseline is recorded and the
  Phase 1 earned-playthrough pillar test passes. `/start` settings
  (`project.stage`/`modes.rigor`/`project.goal`) still unconfirmed/not saved.
- **Phase 0 DONE (2026-12-08): 27/27 suites PASS** (~1,380 checks) +
  ArtCheck/assets PASS (310) + pytest 4 passed. One import defect fixed
  (Windows preset `include_filter="*.json"`). Full record:
  `production/baseline-2026-12-08.md`.
- Story 3 (frontier visibility) implemented: `supply_readout()` single
  source for payout + UI; effective yield/supply/paved shown in frontier
  details and Manor view. `test_supply_lines` PASS 21 checks.
- Campaign probe: pre-Story-1 run reached Act IX at t=3630s (exact
  deterministic match with 2026-12-07 header) and was then **stopped
  deliberately** before Act X to free CPU — recorded as incomplete, not
  a pass. Probe policy optimized with per-pass snapshot counts;
  equivalence vs original verified identical at 900s on current data
  (wall 76s vs 69s — neutral early). **v2 full run launched in
  background** (`--seconds=14400`, current 46-quest data, log
  `mm2-campaign-probe-v2.log`); do not duplicate.
- Story 1 (opening scaffold) implemented: 2 new Act I missions + reorder
  in `data/quests.json` (46 total); chronicle/village fixtures updated.
  Full re-run after Stories 1+2: **28/28 suites PASS** (~1,400 checks).
  Campaign probe still running in background on PRE-Story-1 data (loaded
  at start) — rerun with `--seconds=14400` needed for new-data evidence.
- Story 2 complete: forecast in People + Build panels via shared
  `_forecast_text()`; needs/game-scene/update2 suites PASS.
- Pillar-test kit ready (`production/pillar-test-2026-12-08.md`): fresh
  unaided run protocol + evidence checklist. **Phase 1 gate now waits on
  a human run** (bot probe completion still pending in background);
  Phase 2 seam work stays gated until it passes.
- Post-Phase-1 re-verification: **28/28 suites PASS** and Web export
  verified from this tree (single-threaded preset, 25.6 MB pck); build
  artifacts cleaned. Probe still in Act IX grind on pre-Story-1 data.
- Phase 1 started: `tests/test_save_migration.gd` added and green
  (42 checks: v1–v5 eras, act/unlock derivation, corrupt atomicity,
  on-disk .bak contract). Stories drafted in `production/phase1-stories.md`
  (opening scaffold, staffing forecast, frontier visibility, pillar-test
  protocol). `campaign_probe` (seeded, 10800s budget) running in background
  for bot-reachability evidence — result pending, do not duplicate.
- No new systems/save fields.

## Standing reminders

- Read `AGENTS.md` first: source `.blend` read-only, web export stays
  single-threaded, payload v5/village-v1.json save compatibility, Manor
  Studio lock on `data/buildings.json`, no commit/push/deploy without an
  explicit request.
- `godot` is not on PATH here — use the full-path commands in `project.yaml`.
- Windows export templates are not installed (Web templates are); check
  template presence before promising a Windows build.
