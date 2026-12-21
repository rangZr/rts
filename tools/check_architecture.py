"""Check layer boundaries in source and project settings. Run from any directory."""
from pathlib import Path
import re
import json
import posixpath
import sys

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
CORE = {"match.gd", "rules.gd"}
REMOVED = {"content_registry.gd", "tactics.gd", "valley.gd", "room.gd", "audio.gd"}
LIMITS = {"main.gd": 150, "domain/model/match_state.gd": 500, "hud.gd": 350}
LAYERS = {
    "domain": ("domain/", "content/", "rules.gd"),
    "content": ("content/",),
    "application": ("application/", "domain/", "content/", "rules.gd"),
    "infrastructure": ("infrastructure/", "application/", "app/"),
}
SOURCE = re.compile(r"""(?:\b(?:preload|load)\s*\(\s*|\bextends\s+)["']([^"']+\.gd)["']""")
# Check both strings (catalog IDs and commands) and identifiers (state and methods).
# Underscores delimit tokens, but the shieldguard skill "shieldwall" is unrelated.
REMOVED_FEATURE = re.compile(
    r"(?<![a-z0-9])(?:walls?|gates?|wanderers?|recruit|minion_time|passage_until|occupied_all)"
    r"(?![a-z0-9])|城墙|城门|墙段|墙体|流民", re.I
)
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
    checks = [(r"\bContentRegistry\b|content_registry\.gd|\b(?:HUMAN_V2_KEYS|ALL_LANDMARK_KEYS|R\.COMMAND|R\.DECK)\b", "retired content list or registry")]
    if layer in ("app", "application", "domain", "infrastructure", "presentation") or path in CORE:
        checks.append((r"\b(?:result|receipt|response)\.text\s*(?:[!=]=|\.is_empty\s*\(|:)"
                       r"|\bsession\.(?:order|ai_order|ai_squad|submit)\s*\(.*?\)\s*\.text\b",
                       "command decision must use result.ok or result.code"))
    if path != "application/battle_session.gd":
        checks.append((r"\.apply_command\s*\(|\brouter\.validate\s*\(", "command bypasses session"))
    if path != "domain/model/match_state.gd":
        checks.append((r"\borders\.execute\s*\(", "order bypasses aggregate"))
    if path != "application/command_router.gd":
        checks.append((r"\b(?:Alias|Aliases)\.(?:resolve|display_id)\(", "alias outside router"))
    if layer == "domain":
        checks.append((r"\b(?:Node|SceneTree|ImageTexture|Texture2D|AudioStreamPlayer|TCPServer|StreamPeerTCP|RenderingServer)\b", "engine service in domain"))
    if layer in ("app", "infrastructure", "presentation"):
        checks.append((r"\.(?:economy\.spend|production\.enqueue|combat\.hit|construction\.build|ability\.cast|movement\.send)\s*\(", "game rule bypasses command router"))
    if layer == "content":
        checks.append((r"\b(?:TeamState|UnitState|BuildingState|BattleSession|MatchEvent|SceneTree|Control)\b", "runtime type in content"))
    if path in ("hud.gd", "main.gd", "match.gd"):
        checks.append((r"\b(?:ACTIONS|SQUAD|COMMANDS|ALLOWED_COMMANDS)\s*:?=", "duplicate action list"))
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
        checks.append((r"game/content/(?:catalog|visuals)\.gd|\b(?:DisplayServer|Input|ResourceLoader)\b", "HUD query outside read model"))
        checks.append((r"\b(?:app\.world|MatchState|BattleSession|[a-z_]+\.session\b)|game/(?:match\.gd|domain/)", "HUD must read only a detached model"))
    if layer == "presentation" or path in {"actors.gd", "hud.gd", "meadow.gd", "tide.gd"}:
        checks.append((MUTATION, "write to simulation collection"))
    if layer == "application":
        checks.append((r"game/(?:presentation|infrastructure|app)/", "application dependency"))
    for line_no, line in enumerate(source.splitlines(), 1):
        live = TOKEN.sub(lambda m: "" if m[0].startswith("#") else m[0], line)
        if REMOVED_FEATURE.search(live) or (path == "domain/model/building_state.gd" and re.search(r"\bvar\s+open\b", live)):
            yield f"{path}:{line_no}: removed wall, gate or wanderer feature"
        code = code_line(line)
        for name in SOURCE.findall(code):
            target = (posixpath.normpath(name[6:]) if name.startswith("res://")
                      else posixpath.normpath(posixpath.join("game", posixpath.dirname(path), name)))
            if layer in LAYERS and (not target.startswith("game/") or not target[5:].startswith(LAYERS[layer])):
                yield f"{path}:{line_no}: forbidden {layer} import {target}"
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
        ("domain/model/state.gd", 'const A=preload("../../infrastructure/net/protocol.gd")', True),
        ("domain/model/state.gd", 'const T=preload("team_state.gd")', False),
        ("domain/model/state.gd", "var img: ImageTexture", True),
        ("app/input.gd", "world.apply_command(command)", True),
        ("app/input.gd", 'if result.text!="":cancel()', True),
        ("app/input.gd", 'return not result.text.is_empty()', True),
        ("app/input.gd", 'var err=world.session.order(slot,k,x,y).text', True),
        ("app/input.gd", 'if not result.ok:app.flow.problem(result.text)', False),
        ("application/battle_session.gd", 'if result.code==&"invalid_slot":return result', False),
        ("infrastructure/net/room.gd", "state.production.enqueue(t,id,key)", True),
        ("content/data/foo.gd", "var unit: UnitState", True),
        ("presentation/hud/cards.gd", 'const C=preload("res://game/content/catalog.gd")', True),
        ("rules.gd", "const HUMAN_V2_KEYS=[]", True),
        ("app/menu.gd", "session.order(slot,id)", False),
        ("domain/model/building_state.gd", "var open: bool", True),
        ("domain/model/team_state.gd", "var wanderers: Array", True),
        ("domain/movement.gd", "if b.passage_until > 0: return", True),
        ("domain/setup.gd", "t.minion_time -= dt", True),
        ("domain/construction.gd", "func build_wall():", True),
        ("domain/turn.gd", "update_gates(t)", True),
        ("app/action.gd", 'session.order(0,"wall~1~2~3~4")', True),
        ("application/command_router.gd", 'var a=["gate_auto","gate_toggle"]', True),
        ("content/data/x.gd", 'const ROWS=[{"id":"wall"}]', True),
        ("content/text/x.gd", 'const TITLE="附近的流民"', True),
        ("presentation/panel.gd", "order('recruit')", True),
        ("content/data/units/x.gd", 'const ID="shieldwall"', False),
        ("domain/nav.gd", "var open=[] # old gate", False),
    ]
    for path, line, expected in examples:
        if bool(list(violations(path, line))) != expected:
            raise AssertionError(f"scanner regression: {line}")


def compatibility_issues(files):
    manifest = ROOT / "docs/architecture/compatibility.json"
    registered = json.loads(manifest.read_text(encoding="utf-8"))
    keys = {entry["id"] for entry in registered}
    if len(keys) != len(registered) or keys != {"tide4", "research", "map"}:
        yield "Missing, unreviewed or duplicate compatibility inventory"
    for entry in registered:
        if not entry["reason"].strip() or not entry["remove_when"].strip():
            yield f"Missing retirement criteria for {entry['id']}"
        expected = set(entry["files"])
        actual = {name for name, src in files.items() if re.search(entry["pattern"], src)}
        for name in sorted(actual - expected):
            yield f"{name}: unregistered compatibility reference {entry['id']}"
        for name in sorted(expected - actual):
            yield f"{name}: stale compatibility registration {entry['id']}"
    for name, src in files.items():
        if re.search(r"\b(?:compatibility|compat|legacy)\b", src, re.I):
            if not any(name in entry["files"] for entry in registered):
                yield f"{name}: compatibility source without removal criteria"


def main():
    self_test()
    sources = sorted(GAME.rglob("*.gd"))
    problems = []
    files = {f.relative_to(ROOT).as_posix(): f.read_text(encoding="utf-8-sig") for f in sources}
    for name, source in files.items():
        path = name[5:]
        if path in REMOVED:
            problems.append("Obsolete bridge " + path)
        problems.extend(violations(path, source))
    for path, limit in LIMITS.items():
        if "game/" + path not in files or len(files["game/" + path].splitlines()) >= limit:
            problems.append(f"{path}: missing or at least {limit} lines")
    for name in ("BattleCommand", "CommandResult", "CommandRouter", "BattleSession", "MatchState"):
        if sum(bool(re.search(r"(?m)^class_name " + name + r"\b", src)) for src in files.values()) != 1:
            problems.append("Expected one definition of " + name)
    problems.extend(compatibility_issues(files))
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
