# Claude-Code-Game-Studios for OpenCode (Midnight Manor)

Vendored from <https://github.com/Donchitos/Claude-Code-Game-Studios>
(MIT, Ac 2026 Donchitos — see `.claude/GAME-STUDIOS-LICENSE`) at release
1.3.0 (upstream commit `abc0de79d6ceb0b5d7aa693945849b3937afbe6a`,
2026-11-09), cloned and installed 2026-12-08, and adapted to OpenCode so
the studio workflow can be used on this game.

## What was installed

| Upstream (`.claude/`) | Here | Notes |
|---|---|---|
| `skills/<name>/SKILL.md` (+ references) | `.opencode/skills/<name>/` | Verbatim (78 skills). Claude-only frontmatter (`allowed-tools`, `model: sonnet`, `argument-hint`) is ignored by OpenCode; IDs come from directory names. |
| `agents/<name>.md` (49) | `.opencode/agents/<name>.md` | Converted: `tools:` allowlist -> V2 `permissions` (deny-all, then allows; `disallowedTools` -> trailing denies; `Bash`->`shell`, `Agent`->`subagent`, `Write`/`Edit`->`edit`), `maxTurns` -> `steps`, `mode: subagent`. Claude model aliases dropped — subagents inherit the session model. |
| `docs/`, `engines/`, `genres/`, `rules/`, `hooks/`, `scripts/` | `.claude/<same>/` | Verbatim support material the skills/agents reference by path (templates, hook scripts). |
| `CLAUDE.md`, `LICENSE` | `.claude/CLAUDE.md`, `.claude/GAME-STUDIOS-LICENSE` | Framework operating instructions (reference) and license. Technology Stack in `.claude/CLAUDE.md` was then pinned to Godot/GDScript. |
| `docs/engine-reference/godot/` | `docs/engine-reference/godot/` | Upstream pinned Godot 4.7 reference, copied verbatim; only the `Installed at pin time` row was updated from the probed 4.7.2 editor. |
| `settings.json` hooks + statusline | — | Not ported. OpenCode has no Claude settings-hooks equivalent; `.claude/hooks/*.sh` remain available for skills to run explicitly via the shell tool. |

Deliberately **not** copied: the upstream root scaffold (`src/`,
`studio-tests/`, example `design/`/`production/` content). This project
uses Godot layout instead: `scripts/`, `scenes/`, `art/`, `data/`,
`tests/`, plus minimal `design/` and `production/` working dirs.

## Godot setup (engine branch taken at install)

- Language: **GDScript** (existing Midnight Manor games are GDScript;
  no `.NET` project). The `godot-csharp-specialist` agent stays installed
  but unused unless C# is adopted.
- Renderer **Compatibility**, physics **Jolt**: the 3D + web-target row
  of the engine-shape table (Windows desktop + browser/Safari).
- **Pruned 10 non-Godot agents**: `unity-*` (6), `ue-*` (4),
  `unreal-specialist` (1). 39 agents remain, including all five
  `godot-*` specialists.
- `project.yaml` (primary config) and
  `.claude/docs/technical-preferences.md` (legacy mirror) were dual-written
  with the Godot/GDScript values: engine 4.7.2, probed editor path
  (`godot` is not on PATH), specialist routing, naming, and commands.
- `.claude/engines/engines.tsv` Godot row was corrected to this project's
  roots (`scripts/`, `tests/`, `art/`) and runnable commands. Testing is
  headless SceneTree suites under `tests/`; **gdUnit4 is not installed** —
  the upstream gdUnit4 runner was not wired in. Add it via `/test-setup`
  if wanted, updating `project.yaml` and the preferences file together.

## Using it

OpenCode discovers `.opencode/skills` and `.opencode/agents` automatically
when the session location is this repo.

- **Skills** (~78 studio workflows): mention `@brainstorm`,
  `@dev-story`, `@balance-check`, `@perf-profile`, `@team-polish`, ...
  or just ask naturally ("balance-check the raid economy") and the
  matching skill is advertised.
- **Agents** (39 subagents incl. `godot-gdscript-specialist`,
  `godot-shader-specialist`, `creative-director`, `producer`): ask the
  main agent to delegate, e.g. "use the godot-gdscript-specialist
  subagent to review `scripts/game/main.gd`".

## Known adaptation gaps

- Skill bodies contain Claude-Code shell-injection lines
  (`` !`bash "${CLAUDE_SKILL_DIR}/../../hooks/yaml-helper.sh" ...` ``).
  OpenCode does not execute those in skills; the model reads them as text
  and may run the script itself via the shell tool. Paths resolve because
  `.claude/hooks/` was copied and the skill base dir is provided on load.
- Agent bodies' collaboration protocols ("ask the user") apply through
  the parent agent in OpenCode subagent sessions.
- This project's `AGENTS.md` rules still govern (verification gates,
  save compatibility, web-export constraints). The studio layer is
  workflow guidance on top, not a replacement.

## Refreshing from upstream

```sh
git clone https://github.com/Donchitos/Claude-Code-Game-Studios <path>
python .opencode/game-studios-install.py <path> .
```

Then re-prune `unity-*`/`ue-*`/`unreal-*` agents, re-pin the Technology
Stack in `.claude/CLAUDE.md`, and re-apply the Godot rows in
`project.yaml`, `.claude/docs/technical-preferences.md`, and
`.claude/engines/engines.tsv`. Review the diff before committing a refresh.
