# Pillar Test Kit — Earned Frontier Playthrough (2026-12-08)

Gate for Phase 2 (seam hardening). Protocol from
`production/project-stage-report.md` Phase 1 + `production/phase1-stories.md`.

## Setup (fresh, earned, no fixtures)

- Fresh save: start via the game's New Game confirmation (do not load an
  existing `village-v1.json`). Unmodified `data/` resources as shipped.
- No demo flags (`--map-demo`, `--scout-demo`, `--claim-demo`), no console
  grants, no save editing, no speed tricks beyond the game's own pause.
- Record wall-clock start, game version (Godot 4.7.2), and platform
  (desktop first pass; Safari/phone is Phase 3 certification, not this gate).

## Steps (unaided — no hints from the studio)

1. **Opening (Act I):** follow the Village Path in order: Second Field →
   A Place for Every Hand → A Roof for the Night → **Spears on the
   Wall** (2nd Warrior) → **Hold the First Night** (survive the first
   raid). Note any point where you pause, guess, or feel idle.
2. **First horn:** watch the warning → raid sequence. Did the forecast on
   the People/Build panels (next meal, free beds, unstaffed) change any
   decision you made? Which one?
3. **Act IV frontier:** when Expeditions open, scout one unseen region
   (Prepare Scouting Party), let it secure, then win its frontier battle
   if offered (contested → secured).
4. **Claim:** claim one parcel bordering held land (80 Wood + 30 Gold).
   Confirm the new tiles accept buildings/roads.
5. **Develop + supply:** develop the secured region into an outpost.
   Read its supply line in the frontier details (state × multiplier,
   effective yield, paved roads). If STRAINED: pave roads / research
   Road Masonry until CONNECTED and watch the effective yield change.
6. **Threat choice:** let threat climb toward/past 70 on held land (or
   notice it in the details panel). Choose: patrol now, pave more, or
   develop another region. Write down why you chose it.
7. **The question:** without prompting, say (or write) why the road
   mattered to your manor's income/safety.

## Evidence to capture (in `docs/previews/pillar/`)

- Screenshot per step above (at minimum: first-horn warning, scouting
  departure, claim placed, outpost developed with supply readout,
  threat ≥70 readout).
- Step timestamps (sim clock in the HUD or wall-clock notes).
- One paragraph: where you felt idle/confused/forced, and any soft-lock.

## Pass / fail criteria

**PASS** if, unaided: scouted → secured → claimed → developed an outpost,
saw supply state change yield (or understood why it hadn't yet), faced a
threat/patrol decision, and can say why the road mattered. No demo
fixtures used at any point.

**FAIL → fallback to Direction A** (certify RC at current frontier depth)
if the map is ignored until prompted, the Act IV gates feel unreachable,
or the opening (Act I) stalls without external hints. Record the exact
stall point; it becomes the first Phase 2-negative finding, not a silent
drop.

## Bot evidence (not a substitute)

`tests/campaign_probe.gd` (seeded greedy bot, unmodified data) reached
Act IX at t=3630s on pre-Story-1 data, matching the 2026-12-07 header
exactly; completion on the new quest data still pending (re-run with
`--seconds=14400`). Bot reachability ≠ pillar pass — only the unaided
run above counts for the gate.
