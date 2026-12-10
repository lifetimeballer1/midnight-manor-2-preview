"""Install Claude-Code-Game-Studios into a project's OpenCode layout.

- skills: verbatim copy .claude/skills/* -> .opencode/skills/*
- agents: convert Claude frontmatter -> OpenCode V2 agent files
- support: .claude/{docs,engines,genres,rules,hooks,scripts} verbatim
"""
import json
import re
import shutil
import sys
from pathlib import Path

REPO = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(r"C:\Users\Bubs\AppData\Local\Temp\opencode\Claude-Code-Game-Studios")
PROJ = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(r"C:\Users\Bubs\midnight-manor-2-preview")

TOOL_MAP = {
    "Read": ("read", "*"),
    "Glob": ("glob", "*"),
    "Grep": ("grep", "*"),
    "Write": ("edit", "*"),
    "Edit": ("edit", "*"),
    "NotebookEdit": ("edit", "*"),
    "Bash": ("shell", "*"),
    "WebSearch": ("websearch", "*"),
    "WebFetch": ("webfetch", "*"),
    "Agent": ("subagent", "*"),
}


def parse_frontmatter(text: str):
    m = re.match(r"^---\s*\n(.*?)\n---\s*\n", text, re.S)
    if not m:
        return {}, text
    block, body = m.group(1), text[m.end():]
    try:
        import yaml  # type: ignore

        data = yaml.safe_load(block) or {}
        return data, body
    except Exception:
        data = {}
        for line in block.splitlines():
            if ": " in line:
                k, v = line.split(": ", 1)
                data[k.strip()] = v.strip().strip('"').strip("'")
        return data, body


def perm(action, resource, effect):
    return f'  - action: "{action}"\n    resource: "{resource}"\n    effect: "{effect}"'


def convert_agent(src: Path, dst: Path) -> str:
    text = src.read_text(encoding="utf-8", errors="replace")
    fm, body = parse_frontmatter(text)
    desc = str(fm.get("description", "")).strip()
    if not desc:
        return f"SKIP(no description): {src.name}"
    tools_raw = fm.get("tools", "")
    if isinstance(tools_raw, list):
        tools = [str(t).strip() for t in tools_raw]
    else:
        tools = [t.strip() for t in str(tools_raw).split(",") if t.strip()]
    dis_raw = fm.get("disallowedTools", "")
    if isinstance(dis_raw, list):
        disallowed = [str(t).strip() for t in dis_raw]
    else:
        disallowed = [t.strip() for t in str(dis_raw).split(",") if t.strip()]

    lines = ["---", f"description: {json.dumps(desc, ensure_ascii=False)}", "mode: subagent"]
    max_turns = fm.get("maxTurns")
    if isinstance(max_turns, int) and max_turns > 0:
        lines.append(f"steps: {max_turns}")
    perms = [perm("*", "*", "deny")]
    seen = set()
    for tool in tools:
        mapped = TOOL_MAP.get(tool)
        if mapped and mapped not in seen:
            seen.add(mapped)
            perms.append(perm(mapped[0], mapped[1], "allow"))
    perms.append(perm("skill", "*", "allow"))
    for tool in disallowed:
        mapped = TOOL_MAP.get(tool)
        if mapped:
            perms.append(perm(mapped[0], mapped[1], "deny"))
    lines.append("permissions:")
    lines.extend(perms)
    lines.append("---")
    out = "\n".join(lines) + "\n" + body.lstrip("\n")
    dst.write_text(out, encoding="utf-8")
    return f"agent: {src.stem}"


def copy_tree(src: Path, dst: Path) -> int:
    n = 0
    if not src.exists():
        return 0
    for f in src.rglob("*"):
        if f.is_file():
            target = dst / f.relative_to(src)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(f, target)
            n += 1
    return n


def main() -> int:
    oc = PROJ / ".opencode"
    # 1. Skills verbatim
    n_skills = copy_tree(REPO / ".claude" / "skills", oc / "skills")
    # 2. Agents converted
    agents_dir = oc / "agents"
    agents_dir.mkdir(parents=True, exist_ok=True)
    results = []
    for src in sorted((REPO / ".claude" / "agents").glob("*.md")):
        results.append(convert_agent(src, agents_dir / src.name))
    # 3. Support dirs verbatim under project .claude/
    counts = {}
    for sub in ("docs", "engines", "genres", "rules", "hooks", "scripts"):
        counts[sub] = copy_tree(REPO / ".claude" / sub, PROJ / ".claude" / sub)
    shutil.copy2(REPO / "CLAUDE.md", PROJ / ".claude" / "CLAUDE.md")
    shutil.copy2(REPO / "LICENSE", PROJ / ".claude" / "GAME-STUDIOS-LICENSE")
    print(f"skills files copied: {n_skills}")
    for r in results:
        if r.startswith("SKIP"):
            print(r)
    print(f"agents converted: {sum(1 for r in results if r.startswith('agent:'))} of {len(results)}")
    print("support files:", counts)
    return 0


if __name__ == "__main__":
    sys.exit(main())
