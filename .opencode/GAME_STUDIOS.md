# Claude-Code-Game-Studios for OpenCode (Midnight Manor II)

Vendored from <https://github.com/Donchitos/Claude-Code-Game-Studios>
(MIT, © 2026 Donchitos - see `.claude/GAME-STUDIOS-LICENSE`) on 2026-12-08 and
adapted to OpenCode so the studio workflow can be used on this game.

## What was installed

| Upstream (`.claude/`) | Here | Notes |
|---|---|---|
| `skills/<name>/SKILL.md` (+ references) | `.opencode/skills/<name>/` | Verbatim. Claude-only frontmatter (`allowed-tools`, `model: sonnet`, `argument-hint`) is ignored by OpenCode; IDs come from directory names. |
| `agents/<name>.md` (49) | `.opencode/agents/<name>.md` | Converted: `tools:` allowlist -> V2 `permissions` (deny-all, then allows; `disallowedTools` -> trailing denies; `Bash`->`shell`, `Agent`->`subagent`, `Write`/`Edit`->`edit`), `maxTurns` -> `steps`, `mode: subagent`. Claude model aliases (`sonnet`/`opus`) dropped - subagents inherit the session model. `memory:` field dropped. |
| `docs/`, `engines/`, `genres/`, `rules/`, `hooks/`, `scripts/` | `.claude/<same>/` | Verbatim support material the skills/agents reference by path (templates, Godot engine docs, hook scripts). |
| `CLAUDE.md`, `LICENSE` | `.claude/CLAUDE.md`, `.claude/GAME-STUDIOS-LICENSE` | Framework operating instructions (reference) and license. |
| `settings.json` hooks + statusline | - | Not ported. OpenCode has no Claude settings-hooks equivalent; `.claude/hooks/*.sh` remain available for skills to run explicitly via the shell tool. |

Deliberately **not** copied: the upstream scaffold dirs (`design/`, `production/`,
`src/`, `studio-tests/` at the upstream repo root). This project already has its
own `scripts/`, `data/`, `tests/`, and `docs/`; framework skills create their
`design/`/`production/` working docs at the root only when invoked.

## Using it

OpenCode discovers `.opencode/skills` and `.opencode/agents` automatically when
the session location is this repo (config reloads live; `/reload` forces it).

- **Skills** (~78 studio workflows): mention `@brainstorm`, `@dev-story`,
  `@balance-check`, `@perf-profile`, `@team-polish`, ... or just ask naturally
  ("balance-check the raid economy") and the matching skill is advertised.
- **Agents** (49 subagents incl. `godot-gdscript-specialist`,
  `godot-shader-specialist`, `creative-director`, `producer`): ask the main
  agent to delegate, e.g. "use the godot-gdscript-specialist subagent to review
  `scripts/game/village_sim.gd`". Subagents run in background child sessions
  with the permission sets converted above.
- **Precedence**: project `.opencode/skills` wins over global skills with the
  same ID. If a studio skill shadows one of your global skills in this repo,
  rename the studio directory (the ID follows the directory name).

## Known adaptation gaps

- Skill bodies contain Claude-Code shell-injection lines
  (`` !`bash "${CLAUDE_SKILL_DIR}/../../hooks/yaml-helper.sh" ...` ``).
  OpenCode does not execute those in skills; the model reads them as text and
  may run the script itself via the shell tool. Paths resolve because
  `.claude/hooks/` was copied and the skill base dir is provided on load.
- Agent bodies' collaboration protocols ("ask the user") apply through the
  parent agent in OpenCode subagent sessions.
- This project's `AGENTS.md` rules still govern (verification gates, save
  compatibility, web-export constraints). The studio layer is workflow
  guidance on top, not a replacement.

## Refreshing from upstream

```sh
git clone https://github.com/Donchitos/Claude-Code-Game-Studios <path>
python .opencode/game-studios-install.py <path> .
```

The installer re-copies skills/support verbatim and regenerates converted
agents. Review the diff before committing a refresh.
