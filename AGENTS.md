# Midnight Manor 2 — studio rules

This repo is the Claude-Code-Game-Studios-style studio formed 2026-12-08
(`.opencode/agents/` + `.opencode/skills/`, config in `project.yaml`, map in
`.opencode/GAME_STUDIOS.md`). The current game was imported the same day from
`midnight-manor-2-preview` branch `update/living-frontier` (commit `70d236b`);
this checkout is now the working copy. Studio layer is workflow guidance on
top of the game rules below, not a replacement.

- **Engine (pinned)**: Godot 4.7.2, GDScript, Compatibility renderer, Jolt
  physics. Consult `docs/engine-reference/godot/VERSION.md` before
  version-qualified API use. `godot` is not on PATH here — use the full-path
  commands in `project.yaml`. Layout: `scenes/`, `scripts/`, `art/`, `audio/`,
  `data/`, `tests/`, `design/`, `production/`, `docs/`.
- `project.yaml` is the primary studio config;
  `.claude/docs/technical-preferences.md` is its legacy mirror (keep in sync).
- **The user tests on their phone** (browser web build, portrait ~390x844).
  Phone Safari is the primary test target: every visual, motion or
  performance change must be phone-verifiable (touch targets >= 44px, no
  hover-only interactions), pushed to the preview so it can be tested
  there, and profiled against the phone budget before it is called done.
  Desktop/headless passes are supporting evidence, never the acceptance.
- Game-specific rules carried over from the imported game follow verbatim.

# Midnight Manor 2 (game rules)

- Prefer free Muse Spark via OpenCode Zen for bounded helper drafts, using abstract/redacted briefs only. If its connection refuses a call, do not loop retries or automatically fall back to paid models. Never claim a model was used without a successful invocation. Keep prompts, reads and reports compact; load applicable Godot skills on demand.
- Token budget: keep changes within the requested scope, reuse gathered context, avoid broad/repeated reads and large output dumps, and send only brief meaningful updates. Do not duplicate delegated investigations.
- Read README.md and docs/LIVING_VILLAGE_DELIVERY.md before continuing. Living Village is implemented; the separate asset viewer is retained.
- Preserve Manor 1's gameplay feel when implementing the core-loop port. Use Godot/GDScript, full 3D and a 20x16 starting map.
- Never overwrite or save the user's original Game Assets.blend. Export isolated copies in a separate background Blender process.
- Use art/catalog.json as the authoritative delivered-asset list. Do not silently export reference layouts, LOD duplicates or catalogue-wide rigs.
- Verify with scripts/verify_assets.py, the Python tests and Godot scripts/ArtCheck.gd. Do not claim desktop checks establish web/mobile performance.
- Run targeted tests during iteration. At completion, run the six original GDScript suites (including test_chronicle), the four overhaul suites (test_overhaul_foundation, test_village_needs, test_frontier_battles, test_campaign_actions), and applicable additional regressions once; repeat only when later changes require it. Use the console Godot executable for errors and PASS markers. Preserve the village-v1.json path and v1/v2/v3 saves when writing payload v4. Fixtures do not establish campaign reachability or real phone/browser performance.
- Keep the web export Safari-playable: variant/thread_support=false in export_presets.cfg (threaded builds need COOP/COEP headers GitHub Pages cannot send). CI guards this; never re-enable threads without a host that sends those headers.
- Do not commit, push or deploy without the user's request.
- Manor Studio is the project-local editor extension in addons/manor_studio. Preserve staged/explicit Apply, backup and external-conflict protection. Its tests use scratch files only; never tune data/buildings.json or player saves as a test side effect. Include test_combat_vfx, test_raid_navigation_cache, test_manor_studio and test_home_raid_scoring in applicable final verification.
- Coordinate balance writes: use the Studio model where practical and never manually edit data/buildings.json while a Studio Apply is active. Its lock serializes cooperating writers, not arbitrary external editors.
- Godot+ tool memory: see docs/GODOT_TOOLS.md when choosing editor/runtime tools. Reuse installed add-ons instead of rebuilding their features; use only task-relevant queries, keep output bounded, and do not retry unsupported RPC methods without evidence the connection changed. Available tools are not proof of successful integration or QA.
- Whole-row wall upgrades require the same wall type and level. Preserve explicit cost/highlight confirmation and all-or-nothing spending; ruined matching segments block the row rather than silently shortening it. Include test_wall_rows when verifying wall commands or their UI.
- Living Frontier work is local to this preview checkout on update/living-frontier. Do not commit, push or deploy without explicit instruction. Reuse docs/LIVING_FRONTIER_PLAN.md between phases; do not repeat the whole audit. TerritoryState owns region state and authorized home tiles; Chronicle.regions is its compatibility facade. Payload v5 preserves village-v1.json and v1-v4 migration. Include test_territory_state and test_world_lifecycle in relevant verification. Check the MCP project path before any editor mutation; the connected editor may still target the official checkout.
- Phase 2 map: scripts/game/frontier_map.gd is an idle, data-only Control. Keep unseen names/biomes/factions/rewards concealed and expedition/development gates intact. Include test_frontier_map for UI changes. tests/preview_frontier_map.gd opens a no-village-save sandbox; --map-demo stages region states explicitly for user QA. Do not present demo progression as earned gameplay.
- Phase 3 scouting: scripts/game/exploration.gd owns muster/departing/travel/return phases. Wayfinder recruitable at Act IV; parties 1-4 (scout/ranger/woodward/combat), cost 15 Food + 5 Gold once, Manor keeps ticking, offsite members hide actors not identities. Reserve members against orders/assign/train/frontier dispatch; validate terminal battle bodies before settle. Include test_exploration for UI/save changes. Preview with --scout-demo (Whisperwood unseen, saves disabled).
- Phase 4 claiming: village_sim.claim_reason/claim_parcel over TerritoryState adjacency + secured-region + Act IV + cost (80 Wood + 30 Gold) gates; atomic spend-then-add with validity recheck. Map EXPANSION list with 44px Claim buttons; grid/ground rebuild on claim; camera follows envelope. Preview with --claim-demo. Include test_territory_claiming.
- Phase 5 physical expansion: placement/step/edge-goal sentinels moved off negative coordinates (9999/-9999/-9000); _walk validates via territory point API. Raid ingress derives from the live envelope. Grid draws per claimed parcel; ground plates extend per claim. Include test_physical_expansion.
- Phase 6 outposts: developed regions pay bounded trickles via pending rewards (outpost_paid cycles in v5). ActiveTerritory shows a static hut/banner/lamp; no actors. Include test_region_outposts.
- Phase 7 supply: CONNECTED (masonry + 5 paved roads) / STRAINED / CUT OFF (alarms); multiplies outpost yield; one capped physical cart rolls hall-to-border toward the nearest connected outpost. Include test_supply_lines.
- Phase 8 conflict: threat 0-100 rises +2/min on held land; patrol/conquest victories clear it; 70+ halves outpost yield; shown on map; persisted in v5. Include test_frontier_conflict.
- Phase 9 performance: route memo evicts oldest-32 past 160 entries; stress fixture (400 units, 2 claims, raid) asserts p95 tick < 30ms and capped view nodes. Include test_frontier_stress.
- Phase 10 polish: claim celebration banner; claim price header; native captures for map/details/claim flows. No new audio assets; regional ambience stays future work.
