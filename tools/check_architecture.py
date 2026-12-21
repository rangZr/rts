"""Check layer boundaries in source and project settings. Run from any directory."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
CORE = {"match.gd", "rules.gd", "tactics.gd", "content_registry.gd"}
TREE = r"\b(?:get_tree\s*\(|Input\b|DisplayServer\b|InputEvent\w*\b)"
VIEW = r"\b(?:Node2D|CanvasItem|Control|HUD|draw_\w+)\b"
# Match only the assignment target or a mutating receiver, including nested indexing.
MUTATION = (
    r"\b(?:\w+\.)*(?:teams|units|people|buildings)\b"
    r"(?:\s*(?:\.\w+|\[(?:[^\[\]]|\[[^\]]*\])*\]))*\s*"
    r"(?:(?<![=!<>])[+\-*/%&|^]?=(?!=)|\.(?:append|append_array|clear|erase|remove_at|"
    r"insert|pop_back|pop_front|push_back|push_front|resize|fill|sort|shuffle|reverse|set)\s*\()"
)


# Preserve resource paths, ignore quoted UI prose and trailing comments.
TOKEN = re.compile(r"""(?:"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#.*)""")


def code_line(line):
    def token(match):
        value = match[0]
        return value if not value.startswith("#") and ("game/" in value or ".gd" in value) else " "
    return TOKEN.sub(token, line)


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
    if path == "hud.gd" or path.startswith(("presentation/hud/", "presentation/screens/")):
        checks.append((r"\b(?:app\.world|MatchState|BattleSession|[a-z_]+\.session\b)|game/(?:match\.gd|domain/)", "HUD must read only a detached model"))
    if layer == "presentation":
        checks.append((MUTATION, "write to simulation collection"))
    if layer == "application":
        checks.append((r"game/(?:presentation|infrastructure|app)/", "application dependency"))
    for line_no, line in enumerate(source.splitlines(), 1):
        code = code_line(line)
        for pattern, label in checks:
            if re.search(pattern, code):
                yield f"{path}:{line_no}: {label}"


def self_test():
    examples = [
        ("content/text.gd", 'const tip="HUD area"', False),
        ("content/catalog.gd", 'const Hud=preload("res://game/hud.gd")', True),
        ("content/units.gd", "var node: HUD", True),
        ("domain/combat.gd", 'var x=load("res://game/presentation/widgets/x.gd")', True),
        ("domain/example.gd", "Input.is_mouse_button_pressed(1)", True),
        ("presentation/ui.gd", "if state.teams[0].age==1: return", False),
        ("presentation/ui.gd", "state.teams[0].res[0]-=1", True),
        ("presentation/ui.gd", "state.buildings.clear()", True),
        ("presentation/ui.gd", "if count(state.teams[viewer])>0:label_txt+=suffix", False),
        ("presentation/ui.gd", "if state.teams[0].age>0:state.teams[1].res[0]+=10", True),
        ("presentation/ui.gd", "state.teams[slots[0]].people.pop_front()", True),
        ("presentation/hud/info.gd", "var t=app.world.teams[0]", True),
    ]
    for path, line, expected in examples:
        if bool(list(violations(path, line))) != expected:
            raise AssertionError(f"scanner regression: {line}")


def main():
    self_test()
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
