"""Check layer boundaries in source and project settings. Run from any directory."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
CORE = {"match.gd", "rules.gd", "tactics.gd", "content_registry.gd"}
TREE = r"\b(?:get_tree\s*\(|Input\b|DisplayServer\b|InputEvent\w*\b)"
VIEW = r"\b(?:Node2D|CanvasItem|Control|HUD|draw_\w+)\b"
MUTATION = r"\b(?:\w+\.)*(?:teams|units|people|buildings)\b[^;\n]*?(?:[+\-*/]?=(?!=)|\.(?:append|clear|erase|remove_at|insert|pop_back|push_back)\s*\()"


def violations(path, source):
    layer = path.split("/")[0]
    checks = []
    if layer in ("domain", "application", "content") or path in CORE:
        checks.append((TREE, "engine access in core"))
    if layer == "domain":
        checks.append((r"\b(?:g|state)\._\w+\(", "private simulation callback"))
        checks.extend([(r"game/(?:presentation|infrastructure|app|application)/", "domain dependency"),
                       (VIEW, "drawing in domain")])
    if layer == "content":
        checks.extend([(r"game/(?:domain|application|presentation|infrastructure|app)/|\bMatchState\b|game/(?:hud|match)\.gd", "runtime dependency in content"),
                       (VIEW, "view in content")])
    if layer == "presentation":
        checks.append((MUTATION, "write to simulation collection"))
    if layer == "application":
        checks.append((r"game/(?:presentation|infrastructure|app)/", "application dependency"))
    for line_no, line in enumerate(source.splitlines(), 1):
        code = line.split("#", 1)[0]
        for pattern, label in checks:
            if re.search(pattern, code):
                yield f"{path}:{line_no}: {label}"


def main():
    sources = sorted(GAME.rglob("*.gd"))
    problems = []
    for file in sources:
        problems.extend(violations(file.relative_to(GAME).as_posix(), file.read_text(encoding="utf-8-sig")))
    project = (ROOT / "project.godot").read_text(encoding="utf-8")
    section = re.search(r"(?ms)^\[autoload\]$(.*?)(?=^\[|\Z)", project)
    if section:
        for entry in section[1].splitlines():
            if "=" in entry and entry.strip() != '_mcp_game_helper="*res://addons/godot_ai/runtime/game_helper.gd"':
                problems.append("Unreviewed autoload " + entry)
    for issue in problems:
        print(issue)
    print(f"Architecture: {len(sources)} scripts, {len(problems)} violations")
    return int(bool(problems))


if __name__ == "__main__":
    sys.exit(main())
