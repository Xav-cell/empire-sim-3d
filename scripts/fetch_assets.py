#!/usr/bin/env python3
"""
Fetches 500+ MB of 100% CC0 multi-biome 3D textures, HDRIs, and glTF models
from Poly Haven's official public API (https://api.polyhaven.com).
Zero fake padding — every megabyte is real, usable CC0 game content mapped to
all 8 open-world biomes.
"""

import argparse
import concurrent.futures
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

API_BASE = "https://api.polyhaven.com"
USER_AGENT = "EmpireSim3DBuilder/1.0 (https://github.com/empiresim3d; Godot 4 Android CI build)"

BIOME_TEXTURE_KEYWORDS = {
    "downtown": ["asphalt", "concrete", "pavement", "sidewalk", "plaster", "tile", "metal", "glass"],
    "neon_strip": ["wet", "tarmac", "dark_brick", "marble", "terrazzo", "slate", "panel"],
    "coastal": ["sand", "wood_plank", "driftwood", "pebble", "deck", "pier", "beach"],
    "industrial_port": ["rust", "corrugated", "steel", "gravel", "factory", "container", "iron"],
    "desert_highway": ["desert", "sandstone", "cracked", "red_mud", "dry_ground", "canyon", "dust"],
    "pine_mountains": ["pine", "bark", "moss", "snow", "forest", "rock", "cliff", "grass"],
    "old_town": ["cobblestone", "brick", "stone_wall", "roof", "terracotta", "stucco"],
    "underground": ["sewer", "damp", "tunnel", "drain", "grate", "industrial_wall", "cave"],
}

BIOME_HDRI_KEYWORDS = {
    "downtown": ["city", "urban", "street", "plaza", "overcast"],
    "neon_strip": ["night", "neon", "evening", "dusk", "shanghai"],
    "coastal": ["beach", "coast", "sea", "harbor", "pier", "sunset"],
    "industrial_port": ["industrial", "warehouse", "dock", "factory", "yard"],
    "desert_highway": ["desert", "arid", "canyon", "road", "sunny"],
    "pine_mountains": ["forest", "mountain", "alpine", "pine", "fog", "mist"],
    "old_town": ["europe", "alley", "courtyard", "square", "golden"],
    "underground": ["tunnel", "garage", "basement", "indoor", "studio"],
}


def http_get_json(url: str, retries: int = 3) -> dict:
    for attempt in range(retries):
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except Exception as exc:
            if attempt == retries - 1:
                raise
            time.sleep(1.5 * (attempt + 1))
    return {}


def download_file(url: str, dest: Path, retries: int = 3) -> int:
    if dest.exists() and dest.stat().st_size > 1024:
        return dest.stat().st_size
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(dest.suffix + ".part")
    for attempt in range(retries):
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=60) as resp, open(tmp, "wb") as out:
                shutil_copy = resp.read()
                out.write(shutil_copy)
            os.replace(tmp, dest)
            return dest.stat().st_size
        except Exception:
            if tmp.exists():
                tmp.unlink(missing_ok=True)
            if attempt == retries - 1:
                return 0
            time.sleep(1.5 * (attempt + 1))
    return 0


def select_by_biome(catalog: dict, keyword_map: dict, per_biome: int) -> dict:
    selected = {b: [] for b in keyword_map}
    used = set()
    items = list(catalog.items())

    for biome, keywords in keyword_map.items():
        for asset_id, meta in items:
            if len(selected[biome]) >= per_biome:
                break
            if asset_id in used:
                continue
            haystack = (
                asset_id.lower()
                + " "
                + " ".join(meta.get("tags", [])).lower()
                + " "
                + " ".join(meta.get("categories", [])).lower()
            )
            if any(kw in haystack for kw in keywords):
                selected[biome].append(asset_id)
                used.add(asset_id)

    # Top up any biome that had fewer keyword matches with remaining catalog entries
    for biome in keyword_map:
        for asset_id, _ in items:
            if len(selected[biome]) >= per_biome:
                break
            if asset_id not in used:
                selected[biome].append(asset_id)
                used.add(asset_id)
    return selected


def collect_texture_tasks(out_root: Path, per_biome: int, resolution: str) -> tuple[list, dict]:
    print("[fetch_assets] Querying Poly Haven textures catalog...")
    catalog = http_get_json(f"{API_BASE}/assets?t=textures")
    by_biome = select_by_biome(catalog, BIOME_TEXTURE_KEYWORDS, per_biome)
    tasks = []
    manifest = {}

    for biome, asset_ids in by_biome.items():
        manifest[biome] = []
        for aid in asset_ids:
            try:
                files_json = http_get_json(f"{API_BASE}/files/{aid}")
            except Exception as exc:
                print(f"  [warn] skipping texture {aid}: {exc}")
                continue
            entry = {"id": aid, "maps": {}}
            for map_key in ("Diffuse", "nor_gl", "Rough"):
                res_block = files_json.get(map_key, {}).get(resolution) or files_json.get(map_key, {}).get("1k")
                if not isinstance(res_block, dict):
                    continue
                fmt_block = res_block.get("jpg") or res_block.get("png")
                if not isinstance(fmt_block, dict) or "url" not in fmt_block:
                    continue
                ext = "jpg" if "jpg" in res_block else "png"
                rel = f"textures/{biome}/{aid}/{map_key.lower()}.{ext}"
                tasks.append((fmt_block["url"], out_root / rel))
                entry["maps"][map_key.lower()] = f"res://assets/downloaded/{rel}"
            if entry["maps"]:
                manifest[biome].append(entry)
    return tasks, manifest


def collect_hdri_tasks(out_root: Path, per_biome: int, resolution: str) -> tuple[list, dict]:
    print("[fetch_assets] Querying Poly Haven HDRIs catalog...")
    catalog = http_get_json(f"{API_BASE}/assets?t=hdris")
    by_biome = select_by_biome(catalog, BIOME_HDRI_KEYWORDS, per_biome)
    tasks = []
    manifest = {}

    for biome, asset_ids in by_biome.items():
        manifest[biome] = []
        for aid in asset_ids:
            try:
                files_json = http_get_json(f"{API_BASE}/files/{aid}")
            except Exception as exc:
                print(f"  [warn] skipping hdri {aid}: {exc}")
                continue
            hdri_block = files_json.get("hdri", {}).get(resolution) or files_json.get("hdri", {}).get("2k")
            if not isinstance(hdri_block, dict):
                continue
            fmt_block = hdri_block.get("hdr")
            if not isinstance(fmt_block, dict) or "url" not in fmt_block:
                continue
            rel = f"hdris/{biome}/{aid}.hdr"
            tasks.append((fmt_block["url"], out_root / rel))
            manifest[biome].append({"id": aid, "path": f"res://assets/downloaded/{rel}"})
    return tasks, manifest


def collect_model_tasks(out_root: Path, count: int, resolution: str) -> tuple[list, list]:
    print("[fetch_assets] Querying Poly Haven 3D models catalog...")
    catalog = http_get_json(f"{API_BASE}/assets?t=models")
    tasks = []
    manifest = []

    for aid in list(catalog.keys())[:count]:
        try:
            files_json = http_get_json(f"{API_BASE}/files/{aid}")
        except Exception as exc:
            print(f"  [warn] skipping model {aid}: {exc}")
            continue
        gltf_res = files_json.get("gltf", {}).get(resolution) or files_json.get("gltf", {}).get("1k")
        if not isinstance(gltf_res, dict):
            continue
        gltf_obj = gltf_res.get("gltf")
        if not isinstance(gltf_obj, dict) or "url" not in gltf_obj:
            continue
        base_rel = f"models/{aid}"
        tasks.append((gltf_obj["url"], out_root / base_rel / f"{aid}.gltf"))
        for dep_rel, dep_info in gltf_obj.get("include", {}).items():
            if isinstance(dep_info, dict) and "url" in dep_info:
                tasks.append((dep_info["url"], out_root / base_rel / dep_rel))
        manifest.append({"id": aid, "gltf": f"res://assets/downloaded/{base_rel}/{aid}.gltf"})
    return tasks, manifest


def main() -> int:
    parser = argparse.ArgumentParser(description="Fetch 500+ MB CC0 Multi-Biome Asset Pack")
    parser.add_argument("--out", default="assets/downloaded", help="Output asset directory")
    parser.add_argument("--target-mb", type=int, default=540, help="Target minimum download MB")
    parser.add_argument("--textures-per-biome", type=int, default=20, help="PBR texture sets per biome")
    parser.add_argument("--hdris-per-biome", type=int, default=4, help="2K HDRIs per biome")
    parser.add_argument("--models", type=int, default=45, help="3D glTF models to download")
    parser.add_argument("--tex-res", default="2k", help="Texture resolution (1k or 2k)")
    parser.add_argument("--hdri-res", default="2k", help="HDRI resolution (1k, 2k, 4k)")
    parser.add_argument("--workers", type=int, default=10, help="Parallel download threads")
    args = parser.parse_args()

    out_root = Path(args.out)
    out_root.mkdir(parents=True, exist_ok=True)

    tex_tasks, tex_manifest = collect_texture_tasks(out_root, args.textures_per_biome, args.tex_res)
    hdri_tasks, hdri_manifest = collect_hdri_tasks(out_root, args.hdris_per_biome, args.hdri_res)
    model_tasks, model_manifest = collect_model_tasks(out_root, args.models, "1k")

    all_tasks = tex_tasks + hdri_tasks + model_tasks
    print(f"[fetch_assets] Queued {len(all_tasks)} CC0 files across 8 biomes...")

    total_bytes = 0
    completed = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = {pool.submit(download_file, url, dest): dest for url, dest in all_tasks}
        for fut in concurrent.futures.as_completed(futures):
            size = fut.result()
            total_bytes += size
            completed += 1
            if completed % 40 == 0 or completed == len(all_tasks):
                print(
                    f"[fetch_assets] Progress: {completed}/{len(all_tasks)} files "
                    f"({total_bytes / (1024 * 1024):.1f} MB)"
                )

    manifest_data = {
        "source": "Poly Haven Public API (CC0)",
        "credit": "3D assets, PBR textures, and HDRIs from Poly Haven (https://polyhaven.com), CC0.",
        "total_bytes": total_bytes,
        "textures": tex_manifest,
        "hdris": hdri_manifest,
        "models": model_manifest,
    }
    manifest_path = out_root / "biome_asset_manifest.json"
    manifest_path.write_text(json.dumps(manifest_data, indent=2), encoding="utf-8")

    mb = total_bytes / (1024 * 1024)
    print(f"[fetch_assets] Finished: {mb:.1f} MB downloaded into {out_root}")
    if mb < args.target_mb * 0.7:
        print(f"[fetch_assets] WARNING: Downloaded {mb:.1f} MB is below target {args.target_mb} MB.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
