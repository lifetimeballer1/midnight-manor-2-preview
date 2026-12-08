# Living Frontier: Initial Audit And Technical Plan

Audited 2026-10-07. Read-only gameplay audit; no frontier implementation or new
performance certification has been performed. Reuse this document between phases.

## 1. Repository And Architecture

- Official source: `C:/Users/Bubs/manor-2-godot`, committed baseline `fe04ada`.
  Approved same-level wall-row confirmation changes and tool-memory notes are
  uncommitted there; leave them intact. Source uses Godot 4.7.2/GDScript,
  Compatibility rendering, a 390x844 viewport and a procedural 3D home scene.
- Preview: `C:/Users/Bubs/midnight-manor-2-preview`, baseline `37c64f5`.
  It contains compiled Web files, seven source/test overlays and deployment CI,
  not a complete Godot project. Its README is stale: the actual workflow pins
  official commit `1e51468`, not the current `gbt` branch.
- Workflow `preview.yml:33-42` clones that old source and copies complete overlay
  scripts over it. Changing only `SOURCE_SHA` would overwrite newer overhaul code.
  The current local game script and preview overlay differ by 271/1212 added/deleted
  lines in a no-index comparison. Preview-only fixes need review, not blind copying.
- Revised staging plan accepted through the user's continuation: local full-source
  `update/living-frontier` in the preview repository, seeded from `fe04ada`.
  Approved wall-row changes and the preview-only phone-banner fix are carried
  forward. Preview deployment `main` and the official checkout remain untouched.
  No commits, pushes or deployments are authorized.
- `scenes/game.tscn` has one scripted Node3D root. `village_game.gd` builds terrain,
  decorations, HUD, actors, lighting and effects procedurally. `VillageSim` owns
  gameplay dictionaries and composes Chronicle, Living, Needs, Frontier and HomeRaid.
  Home simulation runs at 20 Hz; visual actor sync is throttled to 20 Hz or slower.
- Frontier combat already uses a separate lightweight battle scene/model. Home
  simulation freezes during its entire active transaction, including settlement.

## 2. Major Fixed-Manor Assumptions

References are to the audited local source; line numbers may move after edits.

| Area | Location | Meaning and required treatment |
|---|---|---|
| Placement/moving | `village_sim.gd:287-291` | Every footprint is confined to 20x16. Check each footprint tile against claimed/buildable territory, not its bounding rectangle. |
| Wall rows | `village_sim.gd:404-419` | Row scans stop at old map edges. Use authority bounds/membership; preserve same type/level and atomic upgrades. |
| Orders/rally | `village_sim.gd:706-716` | Finite unit destinations must remain in the fixed rectangle. Use authorized traversable tiles; hold must not bypass ownership. |
| Local navigation | `village_sim.gd:799-887` | `_inside()` bounds four-neighbor BFS/weighted friendly searches. Preserve local routes; exclude unclaimed holes and remote domains. |
| Worker stands/retreat | `village_sim.gd:937-1028,1418-1436` | Stands, fallback edges and retreat inherit `_inside()`. Retain reachability and distinct reservations. |
| Unit entry/spawn | `village_sim.gd:166-172` | Fixed spawn near (8,10.8); resolve valid reachable home entry without changing old unit coordinates. |
| Cache topology | `village_sim.gd:175-179,848-857,1074-1117,1185-1188` | Route, stand, step and edge caches must invalidate together on ownership/connectivity changes. Enemy routes must remain independent of friendly trail weights. |
| Raid ingress | `village_sim.gd:1568-1601` | Fixed four sides and 0.5/19.5/15.5 positions. Select reachable exposed claimed boundaries; warning and spawn must share one ingress plan. |
| Raid fallback | `village_sim.gd:1694-1750` | Nearest geometric target can be disconnected. Reject invalid ingress; use reachable attack targets instead of awarding a timeout victory for stranded attackers. |
| Trail sampling | `living_village.gd:70-89` | Wear rejects positions beyond 20x16. Bind authoritative membership; never wear unclaimed/remote tiles accidentally. |
| Paving | `living_village.gd:181-199` | Separate fixed bounds. Preserve road-specific gate/trap exceptions, research, wear and cost validation. |
| Road save validation | `living_village.gd:214-237` | At most 320 canonical tile keys in the starter rectangle. Validate against authorized saved territory and explicit capacity limits. |
| Building/unit save validation | `village_sim.gd:2163-2209` | Building footprints, units and orders are constrained to 20x16. v1-v4 keep those rules; v5 validates against staged territory before committing. |
| Grid/ground/border | `village_game.gd:374-393,448-490` | 21/17 grid lines, 40x32m ground and fixed border edges. Generate only active claimed parcels, including irregular boundaries. |
| Outskirts/decoration | `village_game.gd:429-448,493-534` | Fixed decoration coordinates and starter exclusion rectangle. Remove/stream obstructing scenery as land becomes claimed. |
| Map clicks | `village_game.gd:3996-4012` | Old tile boundary rejection blocks expanded selection/building/orders. Delegate to territory APIs. |
| Camera | `village_game.gd:1027-1035,4123-4173` | 2m tiles, fixed render origin, 12-55 zoom, old drag/pinch clamps. Preserve the origin; apply one useful-territory camera clamp to every input path. Keyboard/right/middle motion also needs the common clamp. |
| Effects/shadows | `village_game.gd:569,772,872` | Starter-sized ambient emitter boxes and fixed shadow distance are visual budgets, not world limits. Keep them active-view-local and capped. |
| Frontier arena | `frontier_combat.gd:80-111`, `frontier_battle.gd:28,199,248` | Separate 20x16 tactical domain with different display scale. Do not blindly replace it with world dimensions. |

## 3. Systems To Reuse

- Seven Chronicle region IDs, factions, unlock/research/objective APIs and the
  `unseen -> scouted -> contested -> secured -> developed` state machine.
- Existing region battle dispatch, terminal outcome, JSON snapshot and once-only
  settlement; keep home raid scoring/20% theft separate from frontier outcomes.
- Living trail wear/decay, paving and friendly-only route costs; current shared
  route memo, stand reservations and topology invalidation.
- Existing professions, recruit/workplace definitions, 310-asset catalog,
  Manor UI helpers/44px controls, Manor Studio, bounded combat bursts, power/shadow
  controls, local light pool and native test/capture fixtures.
- Current Frontier UI is a region list, not a spatial fogged world map. Development
  descriptions do not establish physical outposts or production benefits.
- Scouting currently requires combat units, so the keeper-role Wayfinder is
  excluded. Authored profession expedition yields/durations are not consumed.
  Scouting objective credit incorrectly requires contested instead of scouted.
  Address these within Phase 3, with focused regressions.

## 4. Territory Authority And Coordinates

- Add `TerritoryState`, a Node-free RefCounted gameplay model owned by VillageSim.
  Keep authored geometry/biomes/adjacency in JSON; keep mutable gameplay state in
  this model. No second writable ownership or region-progression dictionary.
- Use the existing 52x44 macro-world as the initial strategic domain. Declare a
  Manor macro origin, proposed (16,14), and explicit local<->macro conversion.
  Preserve every legacy building/unit/road coordinate and the existing 2m render
  conversion. North/west expansion can use negative Manor-relative tiles in v5.
- Existing world data mixes home-local landmarks and macro frontier positions.
  Assign stable IDs and explicit coordinate scopes; do not silently reinterpret
  all `tiles` entries. Pale Coast is (46,39) in world data but (49,40) in Chronicle;
  use its Chronicle region ID/position and reconcile the static marker explicitly.
- Start with exactly the original local Rect2i(0,0,20,16). Proposed adjacent parcel
  unit: 4x4 tiles, which divides the starter grid, supports irregular claims and
  fits local navigation. Distant named regions are outpost domains, not automatic
  additions to the home build grid.
- Authority APIs: `is_tile_inside_world`, `territory_for_tile`, `is_tile_claimed`,
  `is_tile_buildable`, `current_playable_bounds`, `can_unit_enter_tile`,
  `can_build_at_tile`. Bounds are envelopes for camera/search sizing only, never
  permission to build or traverse unclaimed holes.
- Preserve Chronicle's public region API as a facade over territory state. Migrate
  existing secured/developed region ownership without issuing payouts or granting
  adjacent building parcels. Do not equate scouted with owned/buildable.

## 5. Godot Ownership And Streaming

- Keep persistent gameplay in RefCounted models, not Node3D instances or autoload
  actors. Game root owns UI, camera and a WorldViewManager child. That manager owns
  instantiated `active_territory.tscn` roots; each root owns its models, decorations,
  local animation, lights, audio and effects. Shared asset Resources may be cached.
- Initial view budget: home plus at most two nearby sector representations; visiting
  a distant outpost swaps presentation domains instead of retaining a hidden full
  home and full remote settlement. Measure and tune this budget, rather than
  claiming it is a mobile guarantee.
- Load/unload only on relevant camera/domain changes, with hysteresis and a bounded
  per-frame creation budget. Persist logical changes first; stop processing/audio,
  cancel view-owned tweens, release navigation handles if any, then queue_free the
  old sector. Clear all cached Node references. Never persist evaluated scene data.
- Data-only regions have zero actors/lights/particles/physics/navigation Nodes.
  Nearby regions use capped representative actors. Interaction/stateful props stay
  individual; batch suitable static decoration using shared MultiMeshes.
- Phase 1 establishes tested authority/lifecycle boundaries while keeping the
  starter experience unchanged. Later phases populate them, rather than adding
  a huge terrain scene before gameplay exists.

## 6. Navigation, Simulation And Raids

- Retain the proven GDScript tile router for loaded local domains; no giant baked
  NavigationRegion3D world. Use a lightweight parcel/region graph for strategic
  routes and existing cached four-neighbor movement for local steps. Only consider
  NavigationRegion3D for a later domain that actually needs free-form surfaces.
- Ownership/road connectivity mutations advance an authority revision and use the
  existing simulation invalidation contract immediately. Cache both reachable and
  unreachable routes; do not allow actors to consume old steps after a claim.
- Expedition parties retain IDs and explicit reservation/phase data. Gate muster
  and departure use local actors; off-map travel uses data timers, not invisible
  running village AI. Remote production/threat uses a coarse active-game clock,
  not one _process callback per territory or new offline progress.
- Preserve current battle/home freeze behavior in Phase 1. Establish a single
  owner for exploration/strategic time in Phase 3 before changing scheduling.
- Define hostile ingress independently of friendly ownership: reachable exposed
  boundaries, not arbitrary tiles in an enclosing rectangle. Preserve existing
  home raid star/loot transactions and same-level wall-row commands.

## 7. Save Migration And Integrity

- Preserve `user://village-v1.json`, backup/archive behavior and IDs/positions.
  Add payload v5 only with explicit v1/v2/v3/v4 migration and an idempotent,
  schema-versioned territory section. Keep definition IDs/coordinate mapping
  stable; save claims, discovery, outpost/party/road/threat/event state, not views.
- Stage territory plus all nested models, validate known IDs, finite/integral
  coordinates, nonoverlap, ownership/region consistency, reachable home claims,
  road membership and expedition references, then commit live state once.
- Migrate existing active expeditions and rewards without running settlement or
  quest payout code. Save new settlement identities atomically with their effects.
- Touched restore validation must also close late-mutation hazards: optional_won
  currently lacks Dictionary validation, raid-stat tallies are typed too early,
  and Chronicle banner elements are not checked before typed assignment.
- Frontier terminal outcomes need body/outcome consistency checks before reward
  settlement; dispatched units need mutation reservations. Cover these during
  expedition integration, not by rewriting the whole save system.

## 8. Expected Files

- Add `data/territories.json`, `scripts/game/territory_state.gd`,
  `scripts/game/world_view_manager.gd`, `scripts/game/active_territory.gd`,
  `scenes/active_territory.tscn`, `tests/test_territory_state.gd` and
  `tests/test_world_lifecycle.gd` for Phase 1.
- Modify relevant sections of `village_sim.gd`, `chronicle.gd`, `living_village.gd`,
  `village_game.gd`, static world metadata and migration tests, without giant
  whole-file rewrites. Keep placement/routing gates starter-only until claiming
  is implemented and authorized; never expose free expansion through new bounds.
- Later phases add the world-map Control, expedition/event definitions, remote
  simulator and domain views as needed. Extend frontier combat/battle, roads,
  campaign/profession data and tests where they already own the behavior.
- Preview staging/CI must test the actual new source and all applicable AGENTS
  suites, not the old pinned source. No official merge, push or deployment here.

## 9. Performance Risks And Baseline

- Offscreen culling sets actor visibility/animation speed but still creates and
  retains every actor (`village_game.gd:1304-1356`). Simulating/rendering all owned
  territories through that loop would defeat the requested small SceneTree.
- Whole-building rebuilds, large weighted local searches, animation/skeleton
  count, individual scenery draws, lights/shadows, texture memory and sector-load
  spikes need measured budgets. Hidden nodes are not streaming.
- Existing historical native first-Horn profile reports combat median 33.341ms,
  p95 34.869ms, peak 443 draw calls, worst tick 8.777ms and route 2.813ms. This is
  desktop baseline evidence, not a new run or phone/Safari certification.
- Fresh before/after runs must use identical fixtures/windows/power settings:
  400 villagers, claims, remote outposts, raid, traveling party, road changes,
  repeated domain swaps and zoomed-out camera. Record frame/tick/route time, nodes,
  objects, memory and draws; assert unloaded regions add no NPC Nodes.
- Preserve Compatibility renderer, battery saver, particle/shadow options,
  `variant/thread_support=false` and JSON exports. Safari/device QA stays a
  separate release gate. Existing ObjectDB warnings and post-PASS shutdown hangs
  are unresolved and must not be reported as clean-exit tests.

## 10. Sequential Phase Gates

1. Architecture: authority/coordinate APIs, staged v5 migration, bounded scene
   lifecycle; starter/legacy-save/corruption/cache/lifecycle regressions.
2. World map: responsive parchment Control, fogged data, pan/select/inspect,
   44px actions; unknown regions must not leak full information.
3. Exploration: profession eligibility, reservations, physical muster/departure,
   strategic travel/discovery, once-only events and saved party phases.
4. Claiming: contest/secure integration, progression/road/builders/cost checks,
   adjacent claim transactions and duplicate-claim rejection.
5. Physical expansion: placement, workers, trails, paving, routes, borders/grid,
   camera and exposed-boundary raids actually work beyond the old rectangle.
6. Development: region-specific outposts, visible transformations and bounded
   strategic production; do not merely add percentage bonuses.
7. Connections: macro roads/supply states and representative local caravans.
8. Conflict: coarse threat/garrisons/road attacks and region-specific patrols.
9. Performance: refine streaming/LOD/staggering/batching from measured stress
   results; lifecycle budgets exist from Phase 1, not only at this late phase.
10. Polish: distinct regional scenery/ambience, transitions, camera and phone UX;
    fresh integration/device/Web QA, no completion claim for just larger terrain.

For each phase: inspect only changed/relevant files, add failing targeted tests,
make coherent bounded edits, verify that phase, report actual results and limits,
then advance. Run applicable existing regressions once at the final phase gate;
repeat only where subsequent changes require it. Never use player saves as fixtures.

## Phase 1 Implementation Notes

- Chronicle's public region dictionary now delegates to TerritoryState. v5 saves
  include a canonical territory section plus Chronicle's legacy region projection;
  validation rejects disagreements. There is one writable runtime state, not two.
- Claim fixtures must be canonical, unique, world-bounded, cardinally connected to
  the Manor and associated with a secured/developed region. Remote ownership does
  not imply local traversability. No player claim command exists yet.
- Saved footprints use tile occupancy rather than quadratic pairwise overlap
  checks. Building capacity follows claimed tiles. v5's authored local-population
  ceiling is 512; a 400-unit save fixture is covered. Legacy validation retains
  its original population ceiling. This is serialization capacity, not a mobile
  rendering/performance guarantee.
- Coordinate validation happens before Vector2i conversion to reject overflow.
  Optional progress, raid tallies and Chronicle banner types are checked before
  live restore. Export strips navigation memos from copies instead of live actors.
- WorldViewManager is idle and caps prototype views at three roots. ActiveTerritory
  currently supplies biome-colored terrain only; the Manor uses the existing
  renderer. Full home presentation unloading, physical outposts, representative
  workers, decoration batching and simulation LOD remain future phases.
- Phase 5 must also replace negative-coordinate placement/worker-stand sentinels,
  generate actual expanded terrain/grid/borders and move raid ingress outward.
  The Phase 1 API/save fixtures do not prove those player flows are complete.

### Phase 1 Verification

- All 18 gameplay suites reported PASS: 1,179 checks, including 76 territory and
  38 lifecycle checks. Seventeen suites exited normally; navigation-cache printed
  PASS (7 checks) but timed out during shutdown. ObjectDB warnings remain.
- Python regression tests: 4/4. Asset hashes/structure and native Godot ArtCheck:
  310 assets verified. Safari threading remains disabled; JSON inclusion remains.
- Lifecycle fixture with normal project autoloads: 673 baseline Nodes, 677 peak
  Nodes while requesting all developed regions, three-root cap, five home actors,
  no remote population, and 20 successful view swaps. These are headless fixture
  measurements, not a full streaming/mobile stress certification.
- Existing 400-villager fixture: 40 simulation ticks in 160ms; first actor sync
  173ms. These startup/CPU observations do not establish phone frame rate.
- Native wall-row verification: 44/44; 390px and 1280px captures inspected in
  docs/previews. No player saves, original Blender source, commits, pushes or
  deployments were used. Next phase: the fogged spatial world map.

## Phase 2: Spatial World Map

- Implemented `frontier_map.gd`, an idle Godot Control with lightweight drawing
  and eight 44px markers. It reads TerritoryState, stone roads and the existing
  active expedition. It does not load remote terrain, NPCs or navigation Nodes.
- Unseen regions conceal names, biomes, factions and benefits. Scouted regions
  reveal details; contested/secured/developed stamps are distinct. Claimed home
  parcels and owned regional outlines are separate. No supply/travel/outpost
  state is invented before those later phases exist.
- Map inspection is available through More > Frontier from the start. Existing
  Act-IV/peace/active-expedition gates, crew preparation, patrols and Regional
  Outposts development costs remain intact. Inspecting/selecting/panning the map
  spends nothing. Explicit legacy development uses its existing transaction.
- Native QA found and fixed crowded marker hitboxes and a clipped desktop chart.
  Fit now shows all markers without overlapping touch targets. Desktop uses a
  centered chart panel; phones scroll the selected 44px action into view.
- `test_frontier_map`: 31 headless checks, 57 native checks, all PASS. Native chart
  and selection captures at 390px/1280px are in docs/previews/frontier-*.png.
  All 19 gameplay suites reported PASS (1,210 checks); Needs and navigation-cache
  timed out after PASS during shutdown. Existing ObjectDB warnings remain.
  Python tests: 4/4. No assets/export settings changed in this phase.
- `tests/preview_frontier_map.gd` provides an isolated native user sandbox.
  `--map-demo` explicitly stages four region states, Act IV and the existing
  development unlock; the village starts paused and village saves are disabled.
  Without that flag it shows a fresh unknown world. Neither is earned progression.
- Preview launched successfully from this checkout and logged demo=true,
  no_save=true. No commits, pushes, official edits or deployments. Await user
  testing before Phase 3's physical exploration/travel integration.

## Phases 4-10 Implementation Notes

- Phase 4 claiming: `claim_reason`/`claim_parcel` gate on adjacency,
  secured/developed linked region, Act IV, alarms, away parties and cost;
  atomic spend + validity recheck. Map EXPANSION list (44px buttons, price
  header, claimable outlines on chart); claim rebuilds grid/ground, moves the
  camera and fires a celebration banner. `test_territory_claiming` (24).
- Phase 5 physical expansion: all placement/step/edge-goal/poof/row-tile
  sentinels moved off negative coordinates; `_walk` validates through the
  territory point API; raid ingress derives from the live envelope; grid draws
  per claimed parcel; ground plates extend per claim. `test_physical_expansion`
  (14). One regression caught and fixed (sealed-stand test used old sentinel).
- Phase 6 outposts: `outpost_paid` cycle ledger in v5; trickles via the capped
  reward queue; static hut/banner/lamp in region views; yield advertised on map.
  `test_region_outposts` (17).
- Phase 7 supply: CONNECTED/STRAINED/CUT OFF from masonry + 5 paved roads +
  alarms; scales outpost yield; one capped hall-to-border cart while connected;
  alarm hides it. `test_supply_lines` (14).
- Phase 8 conflict: threat +2/min on held land, cleared by victories, halves
  yield at 70+, shown on map, persisted and validated in v5. Patrols use real
  battles (8-strong crew for developed garrisons). `test_frontier_conflict` (16).
- Phase 9 performance: route memo evicts oldest-32 past 160 entries (no full
  clear stampede). Stress fixture (400 units, 2 claims, raid, outpost):
  p95 tick 12.3ms, worst 52ms, routes 0.06ms, +16 nodes for 3 capped views,
  idle manager/views/map asserted. `test_frontier_stress` (17).
- Phase 10 polish: claim banner, price header, `--claim-demo` sandbox,
  native 390/1280 captures re-verified (57 map checks). Regional audio not
  added (no assets); stays future work alongside full home-presentation
  unloading and physical outpost workers.
- Final verification: all 25 suites PASS (1,375 checks), Python 4/4, 310
  assets PASS. Shutdown ObjectDB warnings and post-PASS runner hangs remain.
  Desktop/native evidence only; no phone/Safari certification claimed.

## Phase 3: Exploration Parties

- New `exploration.gd` + `data/exploration.json`: phases
  muster > departing > travel > return_travel > returning. Gate/border exit
  selection with reachability checks; sealed maps reject dispatch with no spend.
  Cost 15 Food + 5 Gold once; duration from crew expedition stats (default 120s).
- Wayfinder (`scout`) recruitable at Act IV without waiting for the ridge quest;
  eligible roles scout/ranger/woodward + combat escorts. Fixed the scouting
  objective threshold (scouted, not contested) and training mutation of
  dispatched defenders; battle settle now validates body/outcome consistency.
- Manor keeps ticking during scouting (unlike battle freeze); pause freezes
  strategic travel. Offsite members hide home actors, keep identities, immune to
  home orders/raiders. Recall allowed pre-return; no provision refund.
- Discovery: unseen > scouted, +15 Insight once, one deterministic event reward
  (0/5/10 Gold), expedition credit on return. v5 carries the section; corrupt
  payloads (member/phase/timer/coords/event/early-discovery) rejected cleanly.
- UI: unseen regions show Prepare Scouting Party with eligible-only picker;
  map tracks live party position; recall button with phase tooltips.
- Verification: test_exploration 63 PASS; all 20 suites 1,273 checks PASS;
  Python 4/4; 310 assets PASS. ObjectDB shutdown warnings remain. No commits,
  pushes or deployments. Next: Phase 4 claiming.
