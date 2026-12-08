# Overall Game Polish & Reliability Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Find and fix real friction across performance, UI clarity, bugs, balance, save reliability and audio/feel, with runtime evidence and green regressions, as a dev milestone on `update/living-frontier`.

**Architecture:** Autonomous runtime sweep through the Godot MCP editor connection (simulated input, screenshots, performance monitors) plus a parallel static audit. Findings go into a severity-ranked ledger; fixes land in batches, each followed by its affected suite and a replay of the affected flow.

**Tech Stack:** Godot 4.7.2 / GDScript, Godot MCP tools, PowerShell, the project's 26 GDScript suites + Python asset tests.

**Spec:** `docs/superpowers/specs/2026-12-07-overall-game-polish-design.md`

## Global Constraints

- Branch: `update/living-frontier`; local commits only, no push, no deploy.
- Preserve existing uncommitted work; never discard `.import` churn silently (leave it uncommitted).
- Keep the web export single-threaded (`variant/thread_support=false`).
- No paid generation; never write the original Blender sources.
- Every fix gets evidence in the ledger and a re-run of the affected suite.
- Do not claim Safari/iPhone performance, campaign reachability or balance feel as verified.

---

### Task 1: Baseline and runtime harness

**Files:**
- Create: `docs/OVERALL_POLISH_LEDGER.md`
- Create: `docs/previews/polish/` (captures)

**Interfaces:**
- Produces: ledger format `| id | severity | area | evidence | status |` used by every later task.

- [ ] **Step 1: Confirm the MCP editor targets this checkout**

Call `tools.godot.get_project_info`; expected `project_path` = `C:/Users/Bubs/midnight-manor-2-preview/`. If not, stop and report the mismatch.

- [ ] **Step 2: Launch the game**

Call `tools.godot.play_scene` with the main scene; wait for the game process to report ready.

- [ ] **Step 3: Capture the boot screen at both sizes**

Call `tools.godot.get_game_screenshot` at 390x844 and 1280x800; save to `docs/previews/polish/boot-<width>.png`. Record FPS/memory/draw calls from `tools.godot.get_game_performance`.

- [ ] **Step 4: Write the ledger header**

```markdown
# Overall Polish Ledger (2026-12-07)

Severity: S1 crash/data loss · S2 broken flow · S3 visible glitch/clarity · S4 nicety

| id | severity | area | evidence | status |
|---|---|---|---|---|
```

- [ ] **Step 5: Commit the harness outputs**

```powershell
git add docs/OVERALL_POLISH_LEDGER.md docs/previews/polish
git -c core.autocrlf=false commit -m "docs: start overall polish ledger and boot captures"
```

---

### Task 2: Runtime sweep A - village, HUD, build

**Files:**
- Modify: `docs/OVERALL_POLISH_LEDGER.md`

**Interfaces:**
- Consumes: the running game from Task 1.
- Produces: ledger rows for this flow group.

- [ ] **Step 1: Drive the flow with simulated input**

Using `tools.godot.simulate_sequence` / `simulate_mouse_click` / `simulate_key`:
boot → press Enter Village → open each bottom-bar tab (SHOP, ATTACK, Path, Research, More and every More entry) → select a building card → move the ghost → confirm a build → cancel a second build → select the new building → collect/upgrade panel → close.

- [ ] **Step 2: Capture each screen and the console**

Screenshot every distinct panel at 390x844 (and 1280x800 for layout-sensitive ones). Record any error output from the editor/game console.

- [ ] **Step 3: Log findings**

For each glitch, clipping, unreachable control, wrong label or console error: add a ledger row with severity and evidence path. Touch targets under 44px are S3.

- [ ] **Step 4: Replay once to confirm reproducibility**

Repeat the flow; mark rows `repro` or `intermittent`.

---

### Task 3: Runtime sweep B - workers, raid, frontier, save/reload

**Files:**
- Modify: `docs/OVERALL_POLISH_LEDGER.md`

- [ ] **Step 1: Workers and economy**

Assign a villager, train a unit, confirm resource counters update and no panel goes stale after assignment.

- [ ] **Step 2: Raid**

Trigger the horn, let the warning complete, observe one raid: defenders engage, damage/HP UI updates, ruins/repair states appear, raid resolves.

- [ ] **Step 3: Frontier**

Open More → Frontier; pan/zoom/select a region; open a claimable parcel; open expedition preparation; back out without spending.

- [ ] **Step 4: Save and reload**

Save, capture `user://village-v1.json` state via `tools.godot.execute_game_script`, reload the game, and confirm resources, buildings, workers and frontier state match.

- [ ] **Step 5: Log and replay**

Ledger rows for drops, hitches (record FPS trough), stale panels or state mismatch; replay once for reproducibility.

---

### Task 4: Static audit - saves, UI geometry, audio, balance

**Files:**
- Modify: `docs/OVERALL_POLISH_LEDGER.md`

- [ ] **Step 1: Save round-trip and migration**

In `tests/` fixture style: `export_state` → JSON → `restore_state` for a fresh village and a legacy v1-v4 fixture; corrupt/truncated payload is rejected without partial mutation; `user://village-v1.json` path unchanged.

- [ ] **Step 2: UI geometry**

Grep the UI builders in `scripts/game/village_game.gd` / `village_ui.gd` for hard-coded sizes under 44px on interactive controls; cross-check with the sweep captures.

- [ ] **Step 3: Audio hooks**

Confirm every mood in `data/` is reachable from `manor_music.gd` and that raid/day-night transitions request a mood change; log unreachable moods.

- [ ] **Step 4: Balance snapshot**

Extract costs/production/caps from `data/` and compute time-to-afford for the early game; log outliers (e.g. a research that cannot be funded before the first raid) as balance proposals, not edits.

---

### Task 5: Triage the ledger

**Files:**
- Modify: `docs/OVERALL_POLISH_LEDGER.md`

- [ ] **Step 1: Rank and dedupe**

Sort S1 → S4; merge duplicates; mark each row `fix`, `defer` (with reason) or `blocked` (with reason).

- [ ] **Step 2: Choose the fix batch**

Batch 1 = all S1/S2; batch 2 = S3 with cheap, low-risk fixes.

---

### Task 6: Fix batch 1 (S1/S2)

**Files:**
- Modify: whichever files the ledger names (expected: `scripts/game/village_game.gd`, `village_sim.gd`).

- [ ] **Step 1: Reproduce the first finding**
- [ ] **Step 2: Add or extend a failing check** in the closest existing suite (e.g. `tests/test_command_control.gd` for UI wiring).
- [ ] **Step 3: Run it and confirm the failure**

```powershell
godot --headless --path . --script res://tests/<suite>.gd -- --no-save
```

- [ ] **Step 4: Implement the minimal fix**
- [ ] **Step 5: Re-run the suite; confirm PASS and no new failures**
- [ ] **Step 6: Replay the runtime flow; attach the new capture to the ledger**
- [ ] **Step 7: Mark the row fixed and commit**

```powershell
git add <changed files> docs/OVERALL_POLISH_LEDGER.md
git -c core.autocrlf=false commit -m "fix: <finding> (polish S?)"
```

- [ ] **Step 8: Repeat Steps 1-7 for every S1/S2 row**

---

### Task 7: Fix batch 2 (S3)

- [ ] **Step 1: Repeat the Task 6 loop for each S3 row marked `fix`**
- [ ] **Step 2: For each deferred S3, write the reason in the ledger**

---

### Task 8: Final verification

**Files:**
- Modify: `docs/OVERALL_POLISH_LEDGER.md`, `README.md` (only where behavior changed)

- [ ] **Step 1: Full GDScript regression**

Run all 26 suites from the README, once:

```powershell
godot --headless --path . --script res://tests/<suite>.gd -- --no-save
```

- [ ] **Step 2: Asset and Python gates**

```powershell
python scripts/verify_assets.py
python -m pytest -q
```

- [ ] **Step 3: Re-sweep the fixed flows in the running game; confirm no console errors**
- [ ] **Step 4: Fill the ledger's verification table** (suite → checks → failures)
- [ ] **Step 5: Commit the closing docs**

```powershell
git add docs/OVERALL_POLISH_LEDGER.md README.md
git -c core.autocrlf=false commit -m "docs: close overall polish milestone with verification"
```
