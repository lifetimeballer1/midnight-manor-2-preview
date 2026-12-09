# ADR-0005: Consolidate editor tooling and constrain global time-scale writes

## Status
**Accepted 2026-12-09** (user-approved plugin change). Audit and evidence in
`production/rc-evidence/export-autoloads.md`; G7 now PASS.

## Date
2026-12-09

## Last Verified
2026-12-09 (against `project.godot`, six `plugin.cfg` files, addon scripts, `docs/GODOT_TOOLS.md`, Godot 4.7.2)

## Decision Makers
Studio (user + main agent); engine-specialist and technical-director validation still pending.

## Summary
The imported project enables six editor plugins and carries VFX helpers that write global `Engine.time_scale`; two MCP servers overlap and one has unresolved connection/leak reports. Decision proposed: keep `godot_mcp` as the single primary MCP, make `funplay_mcp` opt-in only, and prove that no MCP autoloads or debug tooling ship in exported builds before RC sign-off — with all mutations blocked on explicit approval.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 |
| **Domain** | Core (editor tooling / runtime autoloads) |
| **Layer** | Tooling (treated as Foundation for verification gating) |
| **Knowledge Risk** | MEDIUM — `VERSION.md` pins 4.7; plugin behavior was read from local addon source, not web docs |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/GODOT_TOOLS.md`, `project.godot`, `addons/*/plugin.cfg`, `addons/godot_mcp/plugin.gd`, `addons/vfx_library/vfx.gd`, `addons/funplay_mcp/core/funplay_core_tools.gd` |
| **Post-Cutoff APIs Used** | None new — decision concerns existing editor plugin hooks (`add_autoload_singleton` / `remove_autoload_singleton`) |
| **Verification Required** | Clean exported build contains no MCP autoloads; during normal play `Engine.time_scale == 1.0` **when no freeze token is active**; non-1.0 baseline restored after a freeze; no unsupported MCP RPC retried without connection change evidence |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | RC certification (Phase 3 gate) |
| **Blocks** | No story — tooling change is independent of gameplay code |
| **Ordering Note** | Should precede editor-assisted refactors so QA observations are trustworthy |

## GDD Requirements Addressed
None (tooling/infrastructure decision; no player-facing requirement).

## Context

### Audit findings (evidence)
- `project.godot` `[autoload]` lists **only** `DevGuard`, `VFX`, `EnvVFX`.
- `[editor_plugins] enabled` lists six add-ons:
  `asset_placer` 1.6.0, `debug_menu` 1.3.0, `funplay_mcp` 0.9.2,
  `godot_mcp` 1.16.0, `manor_studio` 0.1.0, `vfx_library` 1.0.0.
- `addons/godot_mcp/plugin.gd:4-8` injects `MCPScreenshot`, `MCPInputService`,
  `MCPGameInspector` into ProjectSettings on plugin enable and removes them
  in `_exit_tree()` (`:56-59`). `debug_menu/plugin.gd:5-6` similarly injects
  `DebugMenu`; `vfx_library/plugin.gd:6-7` injects `VFX`/`EnvVFX`.
  Therefore the on-disk `project.godot` is not the whole story in a running
  editor session — but a clean CI export, which reads the on-disk file, does
  not inherit session-injected autoloads. **Verify this on a real export**
  rather than assuming it.
- `godot_mcp` is the server exposed to this session as the `godot` tool family
  (167 tools); `godot_get_project_info` succeeded previously while
  `godot_get_editor_state` returned `-32601` (method not found).
- `docs/GODOT_TOOLS.md:50-52` records unresolved Funplay socket-probe errors
  and ObjectDB/resource leaks. Do not retry unsupported RPCs without evidence
  the connection changed.
- A repo-wide `grep -R "Engine.time_scale" scripts/` returns **no matches**: no
  game script writes it. Writes are confined to `addons/vfx_library/vfx.gd`
  (token-based min, never speeds up above baseline: `:32-46`, `:79-99`) and
  `funplay_mcp` tool handlers (`funplay_core_tools.gd:1229`). The VFX freeze
  timer uses `ignore_time_scale=true` (`vfx.gd:96`), so it expires correctly.
  Known defect: `_cleanup_on_exit` hard-sets `1.0` (`vfx.gd:35`) rather than
  `_time_scale_original`, so a non-1.0 baseline is lost on tree exit — add a
  regression test before relying on it. VFX helpers also expose 2D `Camera2D`
  APIs in a 3D game (`vfx.gd:53-73`) — use them only when dimensionally
  appropriate.
- `preview.yml` was made manual-only in the main merge to stop its
  pinned-old-source deploy racing the current build.

### Constraints
- Must not break the editor workflows the user already relies on (Manor Studio,
  debug menu, asset placer, VFX library, MCP-based inspection).
- Must not modify or delete the user's source `Game Assets.blend` or player saves.
- Plugin/autoload changes are runtime-visible; they need explicit user approval.

### Requirements
- One documented primary MCP for QA/editor work.
- No untrusted runtime bridge in a release build.
- Global time writes must be bounded, restored, and visible in QA notes.

## Decision
1. **Primary MCP for tooling tasks: `godot_mcp` (Godot MCP Pro 1.16.0)** — the
   family exposed in this session, whose project-info call has succeeded.
   Its plugin is **disabled by default in `project.godot`** after the G7 fix;
   re-enable it only for an explicit MCP task, then disable again before the
   final export.
2. **`funplay_mcp` 0.9.2 and `debug_menu` 1.3.0 are likewise disabled by
   default** in `[editor_plugins] enabled`; add-on files are retained as
   vendored source. Funplay's socket/leak reports remain unresolved. The
   post-edit re-audit was performed: the clean export contains none of the
   four injected autoload keys. Symmetry note: both MCP plugins inject
   autoloads, so verification covered both.
3. Keep `debug_menu`, `asset_placer`, `manor_studio`, `vfx_library` enabled —
   each has a concrete project role and no unresolved safety report.
4. **Time-scale rule:** gameplay code must never write `Engine.time_scale`;
   only VFX freeze helpers may, via token requests that restore the original
   value. Funplay's `set_time_scale` tool is dev-only and must never appear in
   an exported build's action path.
5. Before RC sign-off, verify from a clean `--headless --export-release "Web"`
   run (and a Windows export once templates are installed) that no MCP or
   debug autoload is present; record the result in the RC evidence folder.
   First read `godot_mcp/plugin.gd`'s `_inject_autoloads` / `_remove_autoloads`
   implementations and diff `project.godot` before and after an editor session:
   if the plugin saves ProjectSettings, injected entries can persist on disk.
   **Established false on 2026-12-09**: `production/rc-evidence/export-autoloads.md`
   shows a clean headless export packs `DebugMenu` and all three MCP autoloads.
   Editor plugins inject them during export even though the on-disk
   `project.godot` lists only DevGuard/VFX/EnvVFX. Resolve before RC.
6. Never retry an unsupported MCP RPC without evidence the connection or
   plugin changed; check the connected editor's project path before mutating
   anything, as it may still target the official checkout.

### Architecture Diagram (RIGHT COLUMN DISPROVEN 2026-12-09 — see G7 evidence)
```
Editor session                     Exported game (clean CI export)
  godot_mcp plugin ---------->        project.godot autoloads only:
    injects MCP* autoloads            DevGuard / VFX / EnvVFX
    (removed on plugin exit)          no MCP*, no DebugMenu  <-- verify
  funplay_mcp (disabled by default)
  debug_menu / manor_studio / asset_placer / vfx_library
```
Actual export contains the four extra autoloads listed in
`production/rc-evidence/export-autoloads.md`. The right column is the target
state after disabling the three tooling plugins before export, not today's
behavior.

### Key Interfaces
- `project.godot [autoload]` and `[editor_plugins] enabled` are the authoritative
  build-time tooling surface.
- `VFX.freeze_frame(duration, time_scale)` is the only sanctioned global time
  write; token expiry restores the original scale, but tree exit hard-sets
  `1.0` — do not rely on a non-1.0 baseline surviving exit.

### Implementation Guidelines
- Must not remove add-on directories; disabling a plugin is reversible.
- Must not claim the export is clean without inspecting an actual export.
- Must not use MCP tool availability as proof of integration or QA.
- Must keep `commands.*` in `project.yaml` pointing at the probed Godot 4.7.2
  executable (`godot` is not on PATH here).

## Alternatives Considered

### Alternative 1: keep both MCP servers enabled
- **Description**: leave the current six-plugin setup untouched.
- **Pros**: no workflow disruption.
- **Cons**: duplicated tool surface; unresolved leak/socket reports; QA ambiguity.
- **Rejection Reason**: an untrusted runtime bridge weakens RC evidence.

### Alternative 2: remove Funplay source from the repo
- **Description**: delete `addons/funplay_mcp` entirely.
- **Pros**: smaller tree, no ambiguous tooling.
- **Cons**: irreversible for a vendored add-on; may break user workflows.
- **Rejection Reason**: not requested; disabling is sufficient and reversible.

### Alternative 3: switch Pages/workflows to Actions-only
- **Description**: change GitHub Pages source from legacy branch deploy to Actions.
- **Pros**: one deploy path.
- **Cons**: repo settings change beyond this ADR's scope; current build already works.
- **Rejection Reason**: separate decision if CI is revisited; `preview.yml` is already manual-only.

## Consequences
- **Positive**: one documented MCP path; clear time-scale ownership; export
  evidence becomes an explicit RC gate.
- **Negative**: Funplay-specific editor commands require re-enabling the plugin
  per task; the ADR stays Proposed until the user approves the `project.godot`
  edit. VFX tree-exit resets time scale to `1.0`, losing a non-1.0 baseline —
  treat as a known defect, not a verified behavior.
- **Validation record**: technical-director and godot-specialist reviews on
  2026-12-09 requested the unverified-export labeling, grep-scope citation,
  time-scale qualification, symmetry note and non-1.0 baseline caveat; all
  incorporated.
- **Follow-up**: add the export-autoload check and a normal-play `Engine.time_scale`
  assertion to the RC evidence plan (Phase 3).
