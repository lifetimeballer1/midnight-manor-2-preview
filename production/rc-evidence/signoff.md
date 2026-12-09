# G10 — RC sign-off sheet (2026-12-09)

Do not mark RC until every blocker below is closed. This sheet records state,
not a verdict.

| Gate | State | Evidence |
|---|---|---|
| G1 suites 28/28 | PASS | `production/baseline-2026-12-08.md` + Phase 2 addendum |
| G2 campaign probe 46/46 | PASS (bot) | probe header + baseline doc |
| G3 human pillar test | **OPEN — deferred by user** | `production/pillar-test-2026-12-08.md` |
| G4 real save migration | PASS with caveat | `production/rc-evidence/real-save-migration.md` |
| G5 Safari/phone | **OPEN — real device needed** | `production/rc-evidence/device-browser.md` |
| G6 hardware stress | **OPEN — desktop fixture only** | same file |
| G7 export autoloads | PASS | `production/rc-evidence/export-autoloads.md` |
| G8 license/polish | CONCERNS | `production/rc-evidence/license-audit.md` |
| G9 Windows export | PASS | `production/rc-evidence/windows-export.md` |
| G10 final sign-off | pending above | this file |

## Remaining work before RC
1. User run of G3 (unaided fresh-save scout→claim→develop→supply→patrol).
2. G5 device/browser pass with retained screenshots.
3. G6 stress on target hardware.
4. G8: license texts for four add-ons, art redistribution terms, balance/art review.
5. Changelog + patch notes from committed history.
6. Zero criticals sign-off by the user.

No deployment or release action without explicit user instruction.
