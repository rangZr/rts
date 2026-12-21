"""Reproduce the P0 reference and the independent land-economy fixture from Git."""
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
P0 = "97f19fd"
PRE = "v0.6.0-pre-refactor"
FIXTURES = ROOT / "tests" / "golden"


def source(commit, path):
    return subprocess.check_output(["git", "show", f"{commit}:{path}"], cwd=ROOT).decode("utf-8-sig")


def run(scratch, script, fixture, key=None):
    output = scratch / "actual.json"
    script = script.replace("res://artifacts/golden-actual.json", "res://" + output.relative_to(ROOT).as_posix())
    path = scratch / "check.gd"
    path.write_text(script, encoding="utf-8")
    result = subprocess.run([CLI, "--headless", "--path", ".", "--script", path.relative_to(ROOT).as_posix()],
                            capture_output=True, cwd=ROOT, timeout=120)
    logs = result.stdout + result.stderr
    if result.returncode or b"ERROR:" in logs or b"FAIL " in logs:
        sys.stderr.buffer.write(logs)
        sys.exit(result.returncode or 1)
    actual = json.loads(output.read_bytes())
    if key:
        actual = actual[key]
    reference = (FIXTURES / fixture).read_bytes()
    if actual != json.loads(reference):
        sys.exit("Historical comparison failed for " + fixture)
    output.unlink()
    print(f"History {fixture} matches {PRE}, SHA-256 {hashlib.sha256(reference).hexdigest()}")


def main():
    if not CLI:
        sys.exit("Godot CLI not found. Set GODOT_BIN.")
    if source(P0, "tests/golden/v060.json").encode() != (FIXTURES / "v060.json").read_bytes():
        sys.exit("The P0 reference changed")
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


if __name__ == "__main__":
    main()
