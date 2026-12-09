# Session State — Midnight Manor II

_Last checkpoint: 2026-12-08 (current game imported; forward brainstorm)._

## Where we are

- **GitHub (2026-12-08/09, user-approved):** work is on
  `lifetimeballer1/midnight-manor-2-preview` in BOTH `studio/phase1` and
  `main`. Direct PR was impossible (unrelated histories), so merged locally
  with `--allow-unrelated-histories -s ours` (both parents preserved,
  fast-forward push, no force-push), keeping preview's published root
  artifacts + loading overlay + preview workflow. `preview.yml` was made
  manual-only so its pinned-old-source deploy cannot race the new build.
  Pages is configured as LEGACY branch deploy from `main` root, not Actions,
  so a fresh single-threaded release export was committed over the root
  `index.*` files (pck 31.8 MB -> 26.1 MB); that is what the browser serves.
  Push updated work to both branches after each completed phase.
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
- Campaign probe v2 COMPLETE (2026-12-08): optimized probe, current
  46-quest data — **46/46 quests**, Act X opened t=5968s, no UNMET,
  all 7 regions secured, ~110 claims, POP 104. (Pre-Story-1 run reached
  Act IX t=3630s exact-match, then stopped deliberately — incomplete.)
  Equivalence of the snapshot optimization verified identical at 900s.
  Bot never develops outposts: develop/supply/threat-choice still need
  the human pillar run. ELAPSED=14400 is the endless-mode cap artifact.
- **User visual check (2026-12-09): preview Pages build "looks good"**
  after merge to main. Visual only, NOT the pillar test pass.
- **User decision (2026-12-09): move to Phase 2 now** with the pillar test
  deferred. Pillar gate stays OPEN; no new systems or persisted save fields.
  Phase 2 is behavior-preserving seam work guarded by all 28 suites.
- **Phase 3 started (2026-12-09): ADR-0005 tooling audit.** Draft ADR at
  `docs/architecture/adr-0005-tooling-consolidation.md`: keep `godot_mcp` as
  primary MCP, `funplay_mcp` opt-in only, no game-script `Engine.time_scale`
  writes, verify no MCP/debug autoloads in a clean export before RC. Audit is
  read-only — no plugin/autoload changes without user approval. Technical
  director + Godot specialist reviews completed 2026-12-09; corrections
  incorporated (unverified-export labeling, grep scope, time-scale
  qualification, both MCPs inject autoloads, non-1.0 baseline defect).
  ADR remains Proposed pending user approval and real export evidence.
- **Phase 3 G7 export inspection FAILED (2026-12-09):** clean headless Web
  export packs `DebugMenu` + all three MCP autoloads (evidence:
  `production/rc-evidence/export-autoloads.md`). ADR diagram corrected.
  **FIXED and re-verified same day (user-approved):** disabled those three
  plugins in `project.godot`; clean export now packs only DevGuard/VFX/EnvVFX
  autoloads; full 28-suite re-run still PASS. G7 PASS; ADR-0005 Accepted.
  RC plan at `production/rc-evidence-plan.md`.
- **RC gates advanced 2026-12-09 (agent-side):** G4 PASS with caveat
  (`production/rc-evidence/real-save-migration.md`, 37 checks from a real
  v5 save downgraded to v1–v4); G7 PASS incl. license-driven export filter;
  G8 CONCERNS (license audit in `production/rc-evidence/license-audit.md`);
  G9 PASS (Windows templates installed, Windows export exit 0); G5/G6/G10
  evidence checklists written (`device-browser.md`, `signoff.md`) but need
  real hardware/user. G3 human pillar still OPEN/deferred.
- **RC release package written (2026-12-09):** `docs/CHANGELOG.md`,
  `docs/patch-notes/1.0.0-rc1.md` (+ archive), `production/releases/release-checklist-1.0.0-rc1.md`
  with Go/No-Go **NOT READY** (honest blockers: G3/G5/G6/G8, version
  number still 1.0.0, no soak, no QA sign-off). Tag `v1.0.0-rc1` marks the
  candidate, not a release. Next real step is the user's pillar run.
- **Visual update requested by user (2026-12-09):** "look better /
  publishable, keep the aesthetic, improve movement of players and
  buildings, everything smooth." Art-director + performance-analyst
  assessments done; plan written at `production/visual-update-plan.md`
  (Workstreams 0 measure → 1 smoothness → 2 motion → 3 visual depth, each
  gated by phone-profile budgets; no shader pack, purpose-built shaders
  only). **Scope locked by user: full sequence.** Workstreams 0–1 DONE
  2026-12-09: benchmark harness `tests/benchmark_village.gd`, incremental
  building view, throttled supply cart, actor-update caching; 28/28 suites
  PASS. Numbers in `production/polish/smoothness-report-2026-12-09.md`
  (rebuild at 149 buildings: ~110 ms → 2.4–3.5 ms unchanged).
  Next: Workstream 2 motion/feel, then Workstream 3 visuals one at a time.
  In-editor debug/MCP tooling is off until explicitly re-enabled.
- **Phase 2 seam extraction DONE (2026-12-09):** new collaborators
  `frontier_economy.gd`, `save_state.gd`, `village_hud.gd`; sim/game scripts
  delegate. Full gate re-run: 28/28 suites PASS, probe signature unchanged
  (900s: 71s/417s/24-of-46), Web release export produced 25.6 MB pck.
  ADR-0004 Accepted; ADR-0005 (tooling consolidation) still Proposed.
  One transient parse error (hud name collision) was caught and fixed.
- Phase 2 planning doc drafted (`docs/architecture/phase2-seam-plan.md`):
  ADR-0001..3 as retrospective records (territory authority, payload v5,
  single-threaded web) and ADR-0004..5 as Proposed plans (god-script
  seam extraction, tooling consolidation). No game code touched; Phase 2
  implementation still gated on the pillar test.
- Opt-in `campaign_probe --develop-outpost` mode added (commit f8316e0):
  spends the real develop_region command once Regional Outposts research
  unlocks (village level 7, 130 Insight) and logs supply_readout/threat.
  Default policy signature verified unchanged at 900s (71s/417s/24-of-46).
  Long opt-in run (9500s budget) running in background; result pending.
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
