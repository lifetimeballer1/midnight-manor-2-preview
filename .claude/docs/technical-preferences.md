# Technical Preferences

<!-- project.yaml at the repo root is the machine-readable source of truth for
     engine, specialists, naming, performance, platform, and testing.framework.
     This file is the human-readable LEGACY FALLBACK: agents and skills resolve
     each key from project.yaml first and fall back here only when the
     project.yaml key is absent. /setup-engine dual-writes both.
     Forbidden patterns and allowed libraries are NOT migrated — they live only
     in this file. Populated by /setup-engine (Godot 4.7.2, GDScript) on
     2026-12-08; updated as decisions are made. -->

## Engine & Language

- **Engine**: Godot 4.7.2 (pinned reference: `docs/engine-reference/godot/VERSION.md`, Godot 4.7)
- **Language**: GDScript
- **Rendering**: Compatibility (`gl_compatibility`) — 3D + web target; must also run in Safari/WebGL2
- **Physics**: Jolt (Godot 4.x default 3D physics engine)

## Input & Platform

- **Target Platforms**: Windows (desktop), Web (browser, incl. Safari/iPhone/iPad)
- **Input Methods**: Keyboard/Mouse, Touch
- **Primary Input**: Keyboard/Mouse
- **Gamepad Support**: Partial
- **Touch Support**: Partial
- **Platform Notes**: Phone-first constraint inherited from Midnight Manor: UI must stay usable at phone portrait sizes, targets ≥44px. Web export is single-threaded (`variant/thread_support=false` in `export_presets.cfg`) because static hosts cannot send the COOP/COEP headers threaded builds require. Desktop headless checks do not establish web/mobile performance.

## Naming Conventions

- **Classes**: PascalCase
- **Variables**: snake_case
- **Signals/Events**: snake_case, past tense (e.g. `health_changed`)
- **Files**: snake_case matching class (e.g. `player_controller.gd`)
- **Scenes/Prefabs**: snake_case matching the file (e.g. `player_controller.tscn`)
- **Constants**: UPPER_SNAKE_CASE (`SCREAMING_SNAKE` in `project.yaml`)

## Performance Budgets

- **Target Framerate**: 60 fps
- **Frame Budget**: 16.6 ms
- **Draw Calls**: [TO BE CONFIGURED — set from the first capture via /perf-profile]
- **Memory Ceiling**: [TO BE CONFIGURED — set from the first capture via /perf-profile]

## Testing

- **Framework**: Headless GDScript SceneTree suites under `tests/` (`godot --headless --path . --script res://tests/<suite>.gd`, exit 1 on failure, `PASS <suite>` on success). gdUnit4 is not installed; add it via `/test-setup` before naming it here or in `project.yaml` `commands.test`.
- **Minimum Coverage**: [TO BE CONFIGURED via /qa-plan once the vertical slice exists]
- **Required Tests**: Balance formulas, gameplay systems, networking (if applicable)

## Forbidden Patterns

- Never overwrite the user's source `Game Assets.blend`; export isolated copies in a separate background Blender process.
- Never re-enable threaded web export without a host that sends COOP/COEP headers.

## Allowed Libraries / Addons

- [None configured yet — add as dependencies are approved]

## Architecture Decisions Log

- [No ADRs yet — use /architecture-decision to create one]

## Engine Specialists

- **Primary**: godot-specialist
- **Language/Code Specialist**: godot-gdscript-specialist (all .gd files)
- **Shader Specialist**: godot-shader-specialist (.gdshader files, VisualShader resources)
- **UI Specialist**: godot-specialist (no dedicated UI specialist — primary covers all UI)
- **Additional Specialists**: godot-gdextension-specialist (GDExtension / native C++ bindings only)
- **Routing Notes**: Invoke primary for architecture decisions, ADR validation, and cross-cutting code review. Invoke the GDScript specialist for code quality, signal architecture, static typing enforcement, and GDScript idioms. Invoke the shader specialist for material design and shader code. Invoke the GDExtension specialist only when native extensions are involved. (A `godot-csharp-specialist` agent is installed but unused while the project is GDScript-only; route `.cs` files to it only if C# is adopted.)

### File Extension Routing

| File Extension / Type | Specialist to Spawn |
|-----------------------|---------------------|
| Game code (.gd files) | godot-gdscript-specialist |
| Shader / material files (.gdshader, VisualShader) | godot-shader-specialist |
| UI / screen files (Control nodes, CanvasLayer) | godot-specialist |
| Scene / prefab / level files (.tscn, .tres) | godot-specialist |
| Native extension / plugin files (.gdextension, C++) | godot-gdextension-specialist |
| General architecture review | godot-specialist |
