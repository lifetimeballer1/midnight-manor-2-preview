# Release Candidate Evidence Plan — Midnight Manor II (2026-12-09)

Phase 3 gate: turn "feature-rich local build" into a defensible release
candidate. This plan is the evidence checklist; it does **not** declare RC.
Open blockers are marked and must be closed before sign-off.

## Gate summary

| # | Gate | Status | Evidence location | Blocker |
|---|------|--------|-------------------|---------|
| G1 | All applicable suites green | PASS (28/28, 2026-12-09) | `production/baseline-2026-12-08.md` + Phase 2 addendum | none |
| G2 | Probe reachability 46/46 current data | PASS (2026-12-08/09) | `tests/campaign_probe.gd` header + `mm2-campaign-probe-v2.log` (local temp; summary in baseline doc) | bot evidence only |
| G3 | Human pillar test (unaided scout→claim→develop→supply→patrol) | **OPEN — user deferred** | `production/pillar-test-2026-12-08.md`, `docs/previews/pillar/` | user run |
| G4 | Real old-save v1→v5 migration on an actual player save | PASS with caveat (2026-12-09) | `production/rc-evidence/real-save-migration.md` | no authentic v1–v4 file available; legacy eras derived from a real v5 save |
| G5 | Safari/phone/browser pass (touch, fps, memory, soak) | OPEN | `production/rc-evidence/device/` | real device |
| G6 | Frontier stress on target hardware | OPEN | `production/rc-evidence/perf/` | desktop fixture only |
| G7 | Clean export has no MCP/debug autoloads | **PASS (2026-12-09)** | `production/rc-evidence/export-autoloads.md` | none — tooling plugins disabled; G8 export filter also removes their add-on files |
| G8 | Balance/art polish + license audit | CONCERNS (2026-12-09) | `production/rc-evidence/license-audit.md` | 4 add-on licenses undocumented; art redistribution terms unconfirmed; balance/art review pending |
| G9 | Windows export build | PASS (2026-12-09) | `production/rc-evidence/windows-export.md` | none — templates installed, export exit 0 |
| G10 | Zero criticals, retained screenshots, changelog | OPEN | `production/rc-evidence/signoff/` | final sign-off |

## Gate details

### G3 — human pillar test
Fresh save (New Game), no demo flags, no save editing. Pass criteria and
capture list in `production/pillar-test-2026-12-08.md`. A visual check of the
live Pages build does **not** close this gate. If it fails, the recorded
fallback is Direction A (certify RC at current frontier depth).

### G4 — real save migration
Need a genuine `village-v1.json` from an older game version (v1–v4), copied
into a scratch `user://` path, loaded through the shipped game, then compared
for preserved buildings/units/quests/resources and no duplicated rewards.
Never overwrite the user's real save. `tests/test_save_migration.gd` covers
synthetic payloads (42 checks) but is not this evidence.

### G5 — browser/device
Use the live `studio/phase1`/`main` Pages build; verify iPhone Safari and
desktop Safari, touch targets ≥44px, single-threaded export (`GODOT_THREADS_ENABLED = false`),
`index.js` console clean, fps/memory over a soak, and no `SCRIPT ERROR`.
Desktop headless checks do not establish these.

### G6 — performance
Run `tests/test_frontier_stress.gd`-class load (400 units, 2 claims, raid)
on target hardware; record p95 tick time and capped view nodes. Current
fixture asserts p95 < 30ms only in headless desktop.

### G7 — export autoload inspection
Export release from a clean tree (`--headless --export-release "Web"`), then
inspect the packed `project.godot` for injected autoload keys
(`MCPScreenshot`, `MCPInputService`, `MCPGameInspector`, `DebugMenu`).
Record actual method and result. Expected: only `DevGuard`, `VFX`, `EnvVFX`.
Do not record "clean" without a real inspection.

### G8 — polish/license
Review `docs/OVERALL_POLISH_LEDGER.md`, `docs/ASSET_LIST.md` and third-party
licenses (universal animation GLB, add-ons, fonts). Retain screenshots of any
balance/art change.

### G9 — Windows export
Install Godot 4.7.2 Windows export templates from the editor, then run
`commands.build` from `project.yaml`. Do not promise a Windows build before
templates exist.

## RC release package (2026-12-09)
- Internal changelog: `docs/CHANGELOG.md` (18 commits since the studio
  checkpoint, categorized).
- Player-facing patch notes: `docs/patch-notes/1.0.0-rc1.md` (archived to
  `production/releases/1.0.0-rc1/patch-notes.md`).
- Release checklist with Go/No-Go: `production/releases/release-checklist-1.0.0-rc1.md`
  → verdict **NOT READY** (G3, G5, G6, G8, version number, soak, QA sign-off).
- Tag `v1.0.0-rc1` marks this candidate build; it is not a declared release.

## Working rules
- No new systems or persisted save fields until G3 is closed (Phase 2 was
  explicitly authorized early; play-feel gate is still open).
- No commit/push/deploy without explicit approval, except the standing
  instruction to push completed work to preview `main` + `studio/phase1`.
- Fixture/bot evidence must be labelled as such; never present it as device
  certification or earned human progression.
