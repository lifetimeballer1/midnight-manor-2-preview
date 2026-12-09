# Project Stage Analysis + Forward Brainstorm — Midnight Manor II

**Date**: 2026-12-08
**Stage**: Production (late) / pre-release stabilization
**Stage Confidence**: CONCERNS — game code is production-complete in several
systems, but studio-format artifacts (GDDs, ADRs, epics, sprints) are absent:
the game's design history lives in `docs/*.md`, not the template pipeline.
Configured stage: none set in `project.yaml` yet (`/start` settings not saved).

Sources: `brainstorm` + `project-stage-detect` + `adopt` + `start` skills;
creative-director, technical-director, producer, game-designer, qa-lead
assessments; `artifact-check.sh` scan; verification runs in this repo.

## Completeness Overview

- Design: 1 template GDD (`design/gdd/game-concept.md`, seeded draft) vs
  **15** real design/delivery docs in `docs/` (Living Village, Cozy Gothic
  overhaul, Living Frontier plan). Template-shaped design coverage is the
  gap, not design thinking.
- Code: **17 files, ~10,400 lines** in `scripts/game/`; two god scripts
  dominate — `village_game.gd` (4,510) and `village_sim.gd` (2,479), ~67%.
  Bounded satellites: `territory_state.gd`, `exploration.gd`,
  `frontier_map.gd` (data-only), `active_territory.gd` (static decor).
- Architecture: **0 ADRs, no architecture doc** (template check ABSENT).
  Decisions are recorded implicitly in `AGENTS.md` phase rules and delivery
  docs — real rules, wrong format for the skills (`adopt` finding).
- Production: no epics/stories/sprints/milestones yet (by design — studio
  formed today); `production/session-state/active.md` is the checkpoint.
- Tests: **31 files** in `tests/*.gd` (27 suites + 4 helpers), dispatch by
  console-Godot PASS markers per `AGENTS.md`. CI: only `.github/workflows/web.yml`.
- Assets: `scripts/verify_assets.py` PASS in this repo (310 assets, 44.9 MB).

## Verification evidence in this repo (2026-12-08)

- Headless editor import: clean after UID-cache rebuild (60 KB cache).
- `tests/test_smoke.gd`: PASS. `test_village.gd`: PASS (106 checks).
  `test_territory_state.gd`: PASS (76 checks). Assets: PASS (310).
- **Phase 0 baseline complete (2026-12-08): all 27 suites PASS** (~1,380
  checks) + ArtCheck PASS (310) + pytest 4 passed. One import defect found
  and fixed (Windows preset `include_filter`). See
  `production/baseline-2026-12-08.md`. Fixture passes still do not prove
  campaign reachability or Safari/phone performance — that is Phase 1/3.

## What the game actually is (de-facto pillars)

1. **Reversible building, costly commitment** — ghost → confirm, cancel
   never spends; wall-row upgrades all-or-nothing.
2. **A village that feeds itself or falters** — food/beds/morale gate
   productivity; paused time never punishes.
3. **Hold the walls when horns sound** — reactive raid defense.
4. **Nothing revealed unearned** — scouting gates frontier knowledge/costs.
5. **Expansion is physical** — claimed parcels extend the real 52×44 world,
   roads, supply lines, threat and raid ingress.

Strongest identity: *a Clash-style manor builder, and also the map grows* —
the Living Frontier. Weakest: three games compete (raid defense, village
needs sim, frontier strategy); Act IV delays the distinctive part; frontier
settlements are actorless (hut/banner/cart/trickle); opening minutes teach
little because starting stock removes scarcity before the first Horn (300s).

## Three directions considered

- **A. Polish to release** — freeze frontier at current depth; campaign
  balance, onboarding, Safari/phone certification. Promise: ship the
  moonlit self-feeding manor in the browser, no install, sooner.
- **B. Deepen Living Frontier (bounded)** — territory becomes the game:
  supply/threat force patrol-vs-pave-vs-develop choices. Promise: *your
  manor is a capital; lose land physically when cut off.* Only direction
  competitors can't copy cheaply; Phases 1–10 built its skeleton.
- **C. Cut to pure village life** — drop map/claim/supply; needs, paths,
  quests, seasonal events. Promise: a haunted village that remembers
  footsteps. Rejected by all reviewers: it discards the game's one
  defensible differentiator and ten phases of working systems.

## Recommendation: B, bounded by a freeze — sequence below

Creative, producer, technical, design and QA assessments converge on the
same sequence; they differ only in emphasis. No new systems until the
frontier loop proves itself in earned (unmodified-resource) play.

### Phase 0 — Baseline (gates everything)
1. Run the full `AGENTS.md` completion suite once in this repo; record the
   red/green list (27 suites + ArtCheck + Python tests + asset verify).
2. Add the missing save-migration suite (v1→v5, `village-v1.json`
   preservation) — named hole in both QA and technical reviews.
3. Freeze inventory: new persisted save fields and new systems pause here.
   **Gate:** known-baseline list published in this file's successor report.

### Phase 1 — Prove the frontier loop, fix the opening (design moves)
1. **Earned playthrough pillar test**: unmodified resources, unaided player
   scouts → secures → claims → sees yield halve when CUT OFF / threat ≥70 →
   chooses patrol vs develop. Pass = player can say *why the road mattered*.
2. **Scaffold the opening** to the first Horn: staged objectives (close a
   wall gap, staff a defender, hold a food reserve, survive wave one).
3. **Staffing forecast UI**: build/hire cards show next food demand, free
   beds, unstaffed workplaces, morale effect — before spending.
4. **Make frontier consequences visible at the manor**: supply status on the
   returning cart/yield, not just map percentages.
**Gate:** pillar test passes unassisted; else fall back to Direction A.

### Phase 2 — Harden the seams (technical)
1. ADR first, then behavior-preserving carve-up: extract persistence and
   presentation seams from `village_game.gd`/`village_sim.gd` (no gameplay
   change; same suites must stay green).
2. Consolidate tooling: one MCP server (two are installed; one RPC already
   returned `-32601`), audit which autoloads/plugins ship in exports, gate
   VFX `Engine.time_scale` use in this 3D game.
**Gate:** suite set green before and after; export autoload list documented.

### Phase 3 — Certify a release candidate (producer + QA gates)
- Earned campaign playthrough evidence; v1→v5 migration on a real save.
- Real Safari/phone/browser pass (single-threaded export, touch, fps,
  soak); `test_frontier_stress`-class load on target hardware.
- Balance/art polish pass, license audit, retained screenshots, zero
  criticals. Windows build only after Windows export templates are installed.
**Gate:** RC criteria in `README.md` met; only then resume feature work
(deepen frontier systems, wall-row drag, equipment, campaigns).

## Adopt gaps (template format vs this game)

Fill, don't regenerate: retro-document pillars into
`design/gdd/game-concept.md`; create `docs/architecture/` with the load-
bearing ADRs (TerritoryState ownership, payload v5 migration, single-
threaded web constraint, god-script seam plan); map `docs/` delivery docs
into a systems index. Full numbered migration plan is the separate
`docs/adoption-plan-2026-12-08.md` (`/adopt`) — not yet written.

## Decision (user, 2026-12-08)

**Freeze + prove frontier (Direction B, bounded) — chosen.** No new
systems or persisted save fields until: (0) the full baseline suite set is
recorded in this repo, and (1) the frontier pillar test passes in an
unmodified-resources playthrough. Then seam hardening, then RC
certification. Fallback if the pillar test fails: Direction A (RC at
current frontier depth).

**User decision 2026-12-09:** proceed to **Phase 2 seam hardening now**,
with the human pillar test explicitly deferred (user reported a visual
check of the live build only). Accepted risk: Phase 2 is behavior-preserving
and guarded by the 28-suite baseline, but the play-feel gate remains OPEN
and must be recorded separately before RC certification. New systems and
new persisted save fields are still forbidden.

Still unconfirmed: `/start` settings (`project.stage`, `modes.rigor`,
`project.goal`) — proposed: stage Production, rigor full (sim + economy +
many systems), goal unconfirmed. Nothing was written to `project.yaml`
for these yet.
