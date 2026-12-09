## Release Checklist: 1.0.0-rc1 -- PC (Windows) + Web

Generated: 2026-12-09
Scope: this project ships as a Windows desktop build and a browser build
(desktop + phone browsers). There is no app-store distribution, no console
target and no Steamworks integration, so store/certification blocks are
scoped out rather than copied in. `project.stage` is not set in
`project.yaml`; the studio's observed stage is late Production / RC
certification (`production/project-stage-report.md`).

### Codebase Health
- Scanned: 23 `.gd` source files under `scripts/`: 0 TODO, 0 FIXME, 0 HACK
  (addons excluded from the count; `docs/GODOT_TOOLS.md` already records
  their known issues separately)
- FIXME count: 0
- HACK count: 0

### Build Verification
- [x] Web release export succeeds (`--headless --export-release "Web"`,
      19.3 MB `.pck`, single-threaded Safari guard intact)
- [x] Windows debug export succeeds (`.exe` 103 MB + 19.3 MB `.pck`,
      templates installed 2026-12-09)
- [ ] Clean build succeeds on all target platforms **and the Windows
      executable is booted** — not run: booting it would write the real
      `user://village-v1.json` save
- [x] All assets included and loading correctly (310 assets verified;
      runtime JSON and `art/catalog.json` packed)
- [ ] Build size within budget ([target size] not yet set)
- [ ] Build version number correctly set — `project.godot` `config/version`
      is `1.0.0`, not `1.0.0-rc1`; decide before tagging the final RC build
- [x] Build is reproducible from tagged commit (tag `v1.0.0-rc1` created on
      the RC commit by this package)

### Quality Gates
- Open bugs (`production/qa/bugs/`): **NOT ASSESSED -- no bug records**
  (no bug files exist; the bug backlog is the Known Issues in
  `docs/CHANGELOG.md`)
- [ ] Zero open S1 (Critical) bugs -- cannot be asserted without bug records
- [ ] Zero open S2 (High) / S3 (Medium) bugs -- same
- [ ] All critical path features tested and signed off by QA -- fixtures
      pass (28/28 suites, 46/46 probe) but no QA sign-off
- [ ] Performance within budgets:
  - [ ] Target FPS met on minimum spec hardware -- **OPEN (G6)**, desktop
        headless stress only (`test_frontier_stress` PASS, p95 not measured
        on hardware)
  - [ ] Memory usage within budget -- **OPEN**, no ceiling set
  - [ ] Load times within budget -- **OPEN**
  - [ ] No memory leaks over extended play -- **OPEN**, add-on leak reports
        unresolved (`docs/GODOT_TOOLS.md`)
- [ ] No regression from previous build -- 28/28 suites green after every
      change, but no previous release to regress against
- [ ] Soak test passed (4+ hours continuous play) -- **NOT RUN**

### Content Complete
- [ ] All placeholder assets replaced -- **OPEN (G8)**: art polish review
      not done
- [x] TODO/FIXME in content files: none found in `scripts/`
- [ ] All player-facing text proofread -- **OPEN**
- [ ] All text localization-ready -- **OPEN**, no localization pass
- [ ] Audio mix finalized and approved -- **OPEN**
- [ ] Credits complete and accurate -- **OPEN**, license audit has four
      add-ons without license texts
      (`production/rc-evidence/license-audit.md`)

### Platform Requirements: PC (Windows)
- [ ] Minimum and recommended specs verified and documented
- [x] Keyboard+mouse controls implemented (desktop build)
- [ ] Controller support tested -- gamepad support is "partial" per
      `technical-preferences.md`, not verified
- [ ] Resolution scaling tested (1080p, 1440p, 4K, ultrawide) -- **NOT RUN**
- [ ] Windowed/borderless/fullscreen modes working -- **NOT RUN**
- [ ] Graphics settings save and load correctly -- **NOT RUN**

### Platform Requirements: Web / phone browser
- [x] Single-threaded export (`GODOT_THREADS_ENABLED = false`) guarded in CI
- [x] Live build reachable at
      https://lifetimeballer1.github.io/midnight-manor-2-preview/
- [ ] iPhone Safari pass, 390x844 portrait -- **OPEN (G5)**
- [ ] Desktop Safari pass, console clean over a soak -- **OPEN (G5)**
- [ ] Touch controls verified in real play -- **OPEN (G5)**
- [ ] No app-store items: not distributed as an app

### Certification
Certification: NOT ASSESSED -- cert tier unknown (`platform.cert_tier` is not
set in `project.yaml`; no Steam/console/itch track is configured).

### Store / Distribution
- [ ] Store page metadata -- no store configured (Pages only)
- [x] Legal notices for framework/add-ons inventoried
      (`production/rc-evidence/license-audit.md`)
- [ ] Third-party license attributions complete -- **OPEN (G8)**, four
      add-ons lack license texts; art redistribution terms unconfirmed
- [ ] Pricing configured -- not a paid release

### Launch Readiness
- [ ] Analytics / telemetry verified -- none configured
- [ ] Crash reporting configured -- none configured
- [ ] Day-one patch prepared -- n/a for Pages deploy
- [ ] On-call schedule for first 72 hours -- not set
- [ ] Community launch announcements drafted -- **OPEN**
- [ ] Rollback plan documented -- feasible: revert the Pages-root commit on
      `main`; not yet written

### Go / No-Go: NOT READY

**Rationale:**
Blocking items before this can be called a release candidate:
1. G3 human pillar test (deferred by the user; visual check only).
2. G5 Safari/iPhone/browser pass and G6 hardware stress with recorded fps
   and p95.
3. G8 license texts (godot_mcp, funplay_mcp, vfx_library, manor_studio), art
   redistribution terms, balance/art review.
4. Build version number (`project.godot` still `1.0.0`).
5. Soak test and memory-leak check.
6. QA sign-off and zero-critical confirmation.

Already evidenced: 28/28 suites, 46/46 probe reachability, real-save
migration (with caveat), export autoload hygiene, Web and Windows exports.

**Sign-offs Required:**
- [ ] QA Lead
- [ ] Technical Director
- [ ] Producer
- [ ] Creative Director
