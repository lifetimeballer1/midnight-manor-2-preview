# Overall Game Polish & Reliability Update

Status: proposed
Date: 2026-12-07
Branch: `update/living-frontier`
Type: dev milestone (no public release, no deploy)

## Goal

Make the whole game feel more polished and reliable by finding and fixing real
friction across performance, UI clarity, bugs, balance, save reliability and
audio/feel. Evidence comes from autonomous runtime sweeps plus the existing
regression suites; no manual play-testing is required from the user.

## Non-goals

- No new content, systems or visual redesign without explicit approval.
- No real-device certification: this run has no iPhone/browser input.
- No public release, version bump or deployment.

## Method

1. **Baseline** - all 26 GDScript suites (1,375 checks), ArtCheck (310 assets),
   `pytest` (4) and `verify_assets.py` (310 assets) are already green on the
   branch.
2. **Runtime sweep via Godot MCP** - launch `scenes/game.tscn`, drive flows with
   simulated mouse/keyboard/action input at 390x844 and 1280x800, capture
   screenshots and FPS/memory/draw-call monitors. Flows: boot, Enter Village,
   HUD and menus, build/place/cancel, collect/upgrade, worker assignment, horn
   and raid, frontier map, claim and expedition, save and reload.
3. **Static audit in parallel** - areas runtime cannot prove: save and migration
   round-trip (`user://village-v1.json`, `export_state`/`restore_state`), corrupt
   save rejection, UI geometry and touch targets, audio mood hooks, balance
   tables.
4. **Friction ledger** - `docs/OVERALL_POLISH_LEDGER.md`, one line per finding:
   severity, area, evidence (screenshot path, console log, code reference),
   status. Severity: S1 crash/data loss, S2 broken flow, S3 visible glitch or
   clarity issue, S4 nicety.

## Fix loop

- Fix in severity-ranked batches (S1/S2 first).
- After each batch: run the affected suite and replay the affected flow.
- One full verification pass at the end, not after every batch.

## Definition of done

- Every S1/S2 finding fixed, or explicitly blocked with a reason.
- Every S3 finding fixed or deliberately deferred in the ledger.
- Final full verification: all 26 suites + ArtCheck + `pytest` + asset verifier.
- Swept flows show no console errors.
- Limits stated honestly: Safari/iPhone performance, campaign reachability and
  balance feel remain unproven without real play-testing.

## Constraints

- Preserve existing uncommitted work; branch is local. Do not push or deploy.
- No paid generation; never write to the original Blender sources.
- Keep `.import` line-ending churn out of commits.
- Keep the web export single-threaded (Safari compatibility guard).
- `village_game.gd` is 186 KB: prefer surgical edits; any refactor needs a green
  suite before and after.

## Risks

- Balance changes are subjective: propose data changes, do not rewrite pacing
  without approval.
- Simulated input may not reach every flow; gaps are documented in the ledger.
- The MCP editor connection may drop: fall back to headless suite runs and say
  so.

## Verification

Commands per the repository README:

```powershell
python scripts/verify_assets.py
python -m pytest -q
godot --headless --path . --script res://tests/<suite>.gd -- --no-save
```
