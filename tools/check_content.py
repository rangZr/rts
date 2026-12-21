"""Run the actual Godot content checks so data and runtime validation cannot drift."""
from pathlib import Path
import os
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
cli = os.getenv("GODOT_BIN") or shutil.which("godot")
if not cli:
    sys.exit("Godot CLI not found. Set GODOT_BIN.")
for case in ("v2_data", "unit/catalog", "unit/render_assets", "unit_art_assets"):
    result = subprocess.run([cli, "--headless", "--path", ".", "--script", f"tests/{case}.gd"],
                            cwd=root, capture_output=True, timeout=120)
    sys.stdout.buffer.write(result.stdout)
    sys.stderr.buffer.write(result.stderr)
    logs = result.stdout + result.stderr
    if result.returncode or b"ERROR:" in logs or b"FAIL " in logs:
        sys.exit(result.returncode or 1)
print("Content validation passed: definitions, roster, registered fallbacks, atlas rows.")
