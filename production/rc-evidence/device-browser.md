# G5/G6 — Browser/device and performance evidence plan (2026-12-09)

Status: **OPEN** — these gates require hardware/browsers not available to the
studio agent. This file is the checklist so the user can close them.

## G5 — Safari / phone / browser
- [ ] Live URL: https://lifetimeballer1.github.io/midnight-manor-2-preview/
- [ ] iPhone Safari (current iOS), portrait 390×844: boot, touch, ≥44px targets
- [ ] Desktop Safari: boot, mouse/keyboard, no `SCRIPT ERROR` in console
- [ ] `index.html` contains `GODOT_THREADS_ENABLED = false` (Safari guard)
- [ ] Console clean over a 10-minute soak; record fps and memory if available
- [ ] New Game → build → first horn → frontier map accessible by touch
- [ ] Screenshots retained under `production/rc-evidence/device/`

Desktop headless suites and native captures are **not** device certification.

## G6 — Performance
- [ ] `tests/test_frontier_stress.gd` (400 units, 2 claims, raid) on target
      hardware: record p95 tick time and capped view nodes. Current desktop
      headless result: PASS 17 checks (not hardware certification).
- [ ] Phone-class device run of the same stress fixture or equivalent play
- [ ] Record p95 target (<30ms) and any frame drops under raid

## Notes
- Web export is single-threaded by standing rule; do not re-enable threads
  without a host that sends COOP/COEP headers.
- Any device failure becomes a P1 RC blocker; record exact device/browser
  version and reproduction steps.
