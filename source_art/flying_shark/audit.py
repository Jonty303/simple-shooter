"""Run inside Blender with the source or master open."""
import json
import sys
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(root / "source_art/player_tank"))
from audit import inventory

out = root / "docs/m04"
out.mkdir(parents=True, exist_ok=True)
(out / (Path(bpy.data.filepath).stem + "-audit.json")).write_text(json.dumps(inventory(), indent=2))
