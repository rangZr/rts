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
result = subprocess.run([cli, "--headless", "--path", ".", "--script", "tests/v2_data.gd"],
                        cwd=root, capture_output=True, timeout=120)
sys.stdout.buffer.write(result.stdout)
sys.stderr.buffer.write(result.stderr)
sys.exit(result.returncode or int(b"ERROR:" in result.stderr + result.stdout))
