"""Reproduce the P0 reference and the independent land-economy fixture from Git."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CLI = os.getenv("GODOT_BIN") or shutil.which("godot")
P0 = "97f19fd03a2a843d7684f26076e8e3e98172df7f"
P8 = "d90b5ba8004a36a1b712ae16468c1233cd290ce8"
PRE = "5d02702dbeaf9fc702f670401583c870e15f13b8"
FIXTURES = ROOT / "tests" / "golden"


def source(commit, path):
    return subprocess.check_output(["git", "show", f"{commit}:{path}"], cwd=ROOT).decode("utf-8-sig")


def execute(path, *args):
    result = subprocess.run([CLI, "--headless", "--path", ".", "--script", path.relative_to(ROOT).as_posix(), *args],
                            capture_output=True, cwd=ROOT, timeout=420)
    logs = result.stdout + result.stderr
    if result.returncode or b"ERROR:" in logs or b"FAIL " in logs:
        sys.stderr.buffer.write(logs)
        sys.exit(result.returncode or 1)
    return logs


def run(scratch, script, fixture, key=None):
    output = scratch / "actual.json"
    script = script.replace("res://artifacts/golden-actual.json", "res://" + output.relative_to(ROOT).as_posix())
    path = scratch / "check.gd"
    path.write_text(script, encoding="utf-8")
    execute(path)
    actual = json.loads(output.read_bytes())
    if key:
        actual = actual[key]
    reference = (FIXTURES / fixture).read_bytes()
    if actual != json.loads(reference):
        sys.exit("Historical comparison failed for " + fixture)
    output.unlink()
    print(f"History {fixture} matches {PRE}, SHA-256 {hashlib.sha256(reference).hexdigest()}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compare-live", action="store_true", help="Also compare all modes and races against the current simulation.")
    options = parser.parse_args()
    if not CLI:
        sys.exit("Godot CLI not found. Set GODOT_BIN.")
    if source(P0, "tests/golden/v060.json").encode() != (FIXTURES / "v060.json").read_bytes():
        sys.exit("The P0 reference changed")
    if source(P8, "tests/golden/economy_land.json").encode() != (FIXTURES / "economy_land.json").read_bytes():
        sys.exit("The pre-removal economy reference changed")
    (ROOT / "artifacts").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ROOT / "artifacts", prefix="history-") as directory:
        scratch = Path(directory)
        prefix = "res://" + scratch.relative_to(ROOT).as_posix() + "/"
        for name in ("match", "tactics", "valley", "rules", "content_registry"):
            code = source(PRE, f"game/{name}.gd").replace("res://game/", prefix)
            # Load the archived script privately without registering a global editor class.
            code = code.replace("class_name ContentRegistry\n", "")
            (scratch / f"{name}.gd").write_text(code, encoding="utf-8")
        original = source(P0, "tests/golden/replay.gd").replace("res://game/", prefix)
        run(scratch, original, "v060.json")
        # Exclude only the removed construction commands. Keep P0's simulator, input
        # order, serialization and checkpoint selection intact. Never write a fixture.
        start = original.index("\t\tfor slot in 4:")
        end = original.index("\tfor i in limit:", start)
        land = original[:start] + original[end:]
        land = land[:land.index("\tif actual.finale.back()")] + "\tquit(0)\n"
        run(scratch, land, "economy_land.json", "economy")
        if options.compare_live:
            # Reuse the original snapshot function, including the original building fields.
            archived = original[:original.index("func replay(")].replace("extends SceneTree", "extends RefCounted")
            (scratch / "archive.gd").write_text(archived, encoding="utf-8")
            log = execute(ROOT / "tools" / "compare_simulations.gd", "--", prefix + "archive.gd")
            if log.count(b"PARITY ") != 12 or b"COMPARISON " not in log:
                sys.exit("Incomplete comparison")
            print(log.decode("utf-8", errors="replace").strip())


if __name__ == "__main__":
    main()
