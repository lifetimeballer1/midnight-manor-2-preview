# Phase 2 Architecture Plan — Seam Hardening (DRAFT, 2026-12-08)

Planning only. **No game code is changed by this document.** Phase 2 stays
gated on the human pillar test (`production/pillar-test-2026-12-08.md`);
all ADRs below are `Proposed`, not accepted. The decisions in ADR-0001..3
are already in force in the code and are recorded here for traceability.

Engine context: Godot 4.7.2, GDScript, Compatibility renderer, Jolt,
3D + single-threaded web target. `docs/engine-reference/godot/VERSION.md`
is the pinned reference; consult it before version-qualified API claims.

## Current shape (evidence)

- `scripts/game/` has 17 files, ~10,400 lines. `village_game.gd` (~4,510)
  and `village_sim.gd` (~2,479) are ~67% of the folder.
- Bounded satellites already exist: `territory_state.gd` (region/authorized
  tile authority), `chronicle.gd` (campaign + `regions` compatibility
  facade), `exploration.gd` (scout phases), `frontier_map.gd` (idle data-only
  Control), `active_territory.gd` (static decor), `living_village.gd`,
  `village_needs.gd`, `world_view_manager.gd`.
- Verification baseline: 28/28 suites PASS; campaign probe 46/46 on
  current data; Web export verified single-threaded.

## ADR-0001 — TerritoryState is the single territory authority (in force)

- **Status**: Proposed (retrospective record — decision already implemented).
- **Decision**: `TerritoryState` owns region state, claims, allowed tiles and
  macro/local coordinate conversion. `Chronicle.regions` is a compatibility
  facade only; no second source of truth.
- **Alternatives**: keep Chronicle ownership (rejected: two divergent maps);
  make claims UI-only (rejected: raids/navigation/grid must obey claims).
- **Consequences**: save v5 must carry both the authority and the facade in
  sync (`_validate_state` rejects mismatched `world.regions` vs
  `chronicle.regions`). Tests: `test_territory_state`,
  `test_territory_claiming`, `test_physical_expansion`, `test_world_lifecycle`.
- **Engine compatibility**: Godot 4.7.2 GDScript, no engine fork; uses plain
  Resource/RefCounted dictionaries, no version-specific APIs. Layer: Foundation.

## ADR-0002 — Payload v5 migration preserves old saves (in force)

- **Status**: Proposed (retrospective record).
- **Decision**: `village-v1.json` stays the save path. v1–v4 payloads migrate
  to v5 without resetting the village: v1/v2 derive Act and unlocks from
  completed quests, stone starts at zero; v3 adds needs/frontier defaults;
  v4 carries Chronicle regions into TerritoryState and backfills exploration,
  outpost_paid and threat. Corrupt or invalid states are rejected atomically.
- **Alternatives**: reset on schema change (rejected: loses earned content);
  silently accept unknown versions (rejected: corrupt saves overwrite good).
- **Consequences**: every new persisted field needs a migration branch, a
  validation rule and a fixture. `tests/test_save_migration.gd` (42 checks)
  and `test_village_needs` cover the current chain; real old-save loading is
  still Phase 3 certification evidence, not a fixture result.
- **Engine compatibility**: JSON round-trip via Godot's `JSON.parse_string`;
  numbers arrive as floats, so version checks use finite-integer semantics.
  Layer: Foundation.

## ADR-0003 — Web export is single-threaded (in force)

- **Status**: Proposed (retrospective record).
- **Decision**: `export_presets.cfg` keeps `variant/thread_support=false` for
  the Web preset. Threaded Godot web builds require COOP/COEP headers static
  hosts cannot send, so Safari refuses to boot them.
- **Alternatives**: threaded build with a custom host (rejected: current
  hosting is GitHub Pages/static); drop web target (rejected: browser is a
  primary platform).
- **Consequences**: CI guards the flag; never re-enable threads without a
  host that sends the headers. All runtime data (`data/*.json`,
  `art/catalog.json`) must be in each preset's `include_filter`.
  Layer: Delivery. Web export from this tree verified 2026-12-08.

## ADR-0004 — Carve persistence and presentation seams from the god scripts (planned)

- **Status**: **Accepted 2026-12-09** (user authorized Phase 2 with the
  pillar test deferred). Implemented behavior-preservingly the same day;
  ADR-0005 remains Proposed.
- **Decision**: extract, in order and without gameplay change:
  1. `SaveState` boundary: export/migrate/validate/restore from `village_sim.gd`
     into a separate script; keep `village-v1.json` path and v1→v5 rules.
  2. `FrontierEconomy` boundary: supply_state/supply_readout/_outpost_tick/
     _threat_tick/claim_gates from `village_sim.gd`, reusing TerritoryState.
  3. `VillageHud` boundary: read-only view models (subsistence forecast,
     supply readout, quest status) from `village_game.gd`; the UI keeps its
     existing controls and the sim keeps all authority.
- **Alternatives**: big-bang rewrite of both scripts (rejected: unverifiable);
  leave as-is (rejected: every feature collides in the same 4.5k-line file).
- **Consequences / acceptance**: before-and-after runs of all 28 suites must
  be green with identical PASS markers; `test_save_migration`, `test_territory_state`,
  `test_supply_lines`, `test_game_scene` are the canaries. No new save fields,
  no changed quest data, no new systems while the freeze is in force.
- **Engine compatibility**: GDScript `RefCounted` collaborators passed into
  `Node` scripts; no autoload additions. Layer: Foundation.

## ADR-0005 — Consolidate editor tooling (planned)

- **Status**: Proposed; full audit and draft in
  `docs/architecture/adr-0005-tooling-consolidation.md`
  (2026-12-09). No plugin/autoload mutation without user approval.
- **Decision**: choose one MCP server for editor/runtime work. Two are
  installed (`godot_mcp` and `funplay_mcp`); `docs/GODOT_TOOLS.md` records one
  RPC returning `-32601` and unresolved leak reports. Audit which plugins and
  autoloads actually ship in exported builds; gate `Engine.time_scale` writes
  from VFX helpers in this 3D game.
- **Alternatives**: keep both (rejected: untrusted QA surface, duplicated tools).
- **Consequences**: verify the connected editor's project path before any
  mutation (it may still target the official checkout). Layer: Tooling.

## Dependencies and order

- ADR-0001 and ADR-0003 constrain ADR-0002 and ADR-0004.
- ADR-0004 depends on ADR-0002 (save boundary first) and ADR-0001 (territory
  authority stays untouched).
- ADR-0005 is independent but should precede editor-assisted refactors.

## Implementation record (2026-12-09)

Extracted and delegated:
- `scripts/game/frontier_economy.gd` — supply state/readout, outpost trickle
  and threat growth; `village_sim.gd` delegates (`_paved_roads`,
  `supply_state`, `supply_readout`, `_outpost_tick`, `_threat_tick`).
- `scripts/game/save_state.gd` — v1→v5 migration branches and file I/O
  (backup rotation, corrupt-primary fallback, refuse-to-overwrite);
  `village_sim.gd` delegates (`_migrate`, `_migrate_v4`, `save_game`,
  `load_game`). Validation and field restore remain in `village_sim.gd`,
  where they are coupled to sim fields — a deliberate smaller seam.
- `scripts/game/village_hud.gd` — read-only view models for the subsistence
  forecast and supply text; `village_game.gd` delegates via `hud_model`
  (the existing `hud` Label name was preserved).

Verification: **28/28 suites PASS** (same check counts as pre-seam);
campaign probe signature unchanged at 900s (Act II 71s, Act III 417s,
24/46 quests); Web release export produced a 25.6 MB `.pck` with the
single-threaded preset. During implementation one parse error from a
name collision (`hud` Label vs view model) was caught by `test_combat_vfx`
and fixed before the full run — recorded, not hidden.

## Gate reminder

Do not start ADR-0004 implementation until the human pillar test passes and
the decision is recorded in `production/project-stage-report.md`. If the
pillar test fails, the documented fallback is Direction A (certify an RC at
current frontier depth); this plan would then be deprioritized, not discarded.
