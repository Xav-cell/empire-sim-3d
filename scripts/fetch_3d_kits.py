#!/usr/bin/env python3
"""
Downloads official 100% CC0 3D GLB/GLTF model packs directly from GitHub during CI
and writes res://assets/kits/kit_manifest.json so Godot scenes load real 3D buildings,
roads, cars, characters, shelves, crates, and grocery products (zero BoxMesh cubes).
"""

import json
import shutil
import subprocess
import sys
from pathlib import Path

KITS = [
    ("city", "https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0.git", "addons/kaykit_city_builder_bits/Assets/gltf"),
    ("furniture", "https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0.git", "addons/kaykit_furniture_bits/Assets/gltf"),
    ("restaurant", "https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0.git", "addons/kaykit_restaurant_bits/Assets/gltf"),
    ("props", "https://github.com/mintdotgg/free-low-poly-models.git", "glb"),
]


def main() -> int:
    out_root = Path("assets/kits")
    tmp_root = Path(".tmp_kits")
    out_root.mkdir(parents=True, exist_ok=True)
    manifest = {"buildings": [], "roads": [], "cars": [], "street_props": [], "boxes": [], "furniture": [], "products": [], "characters": []}

    for name, url, subpath in KITS:
        dest = out_root / name
        if dest.exists() and any(dest.rglob("*.gl*")):
            print(f"[fetch_3d_kits] Reusing cached kit: {name}")
        else:
            clone_dir = tmp_root / name
            if clone_dir.exists():
                shutil.rmtree(clone_dir)
            print(f"[fetch_3d_kits] Cloning CC0 kit {name} from {url} ...")
            subprocess.run(["git", "clone", "--depth", "1", url, str(clone_dir)], check=True)
            src = clone_dir / subpath
            if dest.exists():
                shutil.rmtree(dest)
            shutil.copytree(src, dest)
            shutil.rmtree(clone_dir, ignore_errors=True)

        # Index all .gltf / .glb files into clean semantic buckets
        for f in sorted(dest.rglob("*")):
            if f.suffix.lower() not in (".gltf", ".glb"):
                continue
            res_path = "res://" + f.as_posix()
            stem = f.stem.lower()
            if name == "city":
                if stem.startswith("building_") and "withoutbase" not in stem:
                    manifest["buildings"].append(res_path)
                elif stem.startswith("road_"):
                    manifest["roads"].append(res_path)
                elif stem.startswith("car_"):
                    manifest["cars"].append(res_path)
                elif stem.startswith("box_"):
                    manifest["boxes"].append(res_path)
                elif any(k in stem for k in ("streetlight", "trafficlight", "bench", "dumpster", "firehydrant", "bush", "watertower")):
                    manifest["street_props"].append(res_path)
            elif name == "furniture":
                manifest["furniture"].append(res_path)
            elif name == "restaurant":
                manifest["products"].append(res_path)
            elif name == "props":
                if "character" in stem:
                    manifest["characters"].append(res_path)
                elif any(k in stem for k in ("baguette", "burger", "cake", "pizza", "coffee", "soda", "milk", "bread", "cheese", "apple", "banana", "crate", "bottle")):
                    manifest["products"].append(res_path)

    if tmp_root.exists():
        shutil.rmtree(tmp_root, ignore_errors=True)

    # Cap overly huge lists to keep mobile import fast while keeping rich variety
    manifest["products"] = manifest["products"][:60]
    manifest["furniture"] = manifest["furniture"][:40]
    manifest["characters"] = manifest["characters"][:16]

    manifest_path = out_root / "kit_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    summary = {k: len(v) for k, v in manifest.items()}
    print(f"[fetch_3d_kits] Ready! Asset buckets: {summary}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
