#!/usr/bin/env python3
"""Validates Empire Market 3D v13.0 project structure & res:// script references."""
import re, sys
from pathlib import Path

root = Path(".")
proj = (root / "project.godot").read_text(encoding="utf-8")
assert 'run/main_scene="res://scenes/main.tscn"' in proj, "Missing main_scene"
gd_files = sorted(root.rglob("*.gd"))
assert len(gd_files) >= 8, f"Expected >= 8 GDScript files, got {len(gd_files)}"

missing = []
for f in [root / "project.godot", root / "scenes/main.tscn"]:
    txt = f.read_text(encoding="utf-8")
    for m in re.findall(r'res://([A-Za-z0-9_./-]+\.(?:gd|tscn|svg))', txt):
        if not (root / m).exists():
            missing.append(m)

if missing:
    print("MISSING REFERENCES:", missing)
    sys.exit(1)

print(f"VERIFICATION PASSED: {len(gd_files)} GDScript files, main scene & autoloads valid (v13.0).")
