#!/usr/bin/env python3
"""Static integrity verifier for merged Empire Sim 3D (Blocks 1-6)."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    errors = []
    # Check all res:// references in project.godot, scenes/*.tscn, and scripts/**/*.gd
    res_pattern = re.compile(r'res://([A-Za-z0-9_./-]+\.(?:gd|tscn|svg|keystore))')
    for file_path in list(ROOT.glob("project.godot")) + list(ROOT.rglob("*.tscn")) + list(ROOT.rglob("*.gd")):
        text = file_path.read_text(encoding="utf-8")
        for match in res_pattern.findall(text):
            if match.startswith("assets/"):
                continue  # Downloaded/generated during CI
            if not (ROOT / match).exists():
                errors.append(f"Missing res://{match} referenced in {file_path.relative_to(ROOT)}")

    # Verify all 16 business scripts/entries exist
    expected_biz_scripts = [
        "scripts/businesses/business_base.gd",
        "scripts/businesses/motel_biz.gd",
        "scripts/businesses/gaming_cafe_biz.gd",
        "scripts/businesses/ghost_kitchen_biz.gd",
        "scripts/businesses/pharmacy_biz.gd",
        "scripts/businesses/laundromat_biz.gd",
        "scripts/businesses/freight_warehouse_biz.gd",
        "scripts/businesses/scrapyard_biz.gd",
        "scripts/businesses/nightclub_biz.gd",
        "scripts/businesses/real_estate_biz.gd",
        "scripts/businesses/pawn_shop_biz.gd",
        "scripts/businesses/botanical_ops_biz.gd",
        "scripts/businesses/crypto_datacenter_biz.gd",
        "scripts/businesses/armored_logistics_biz.gd",
        "scripts/businesses/resort_lounge_biz.gd",
        "scripts/businesses/harbor_terminal_biz.gd",
    ]
    for rel in expected_biz_scripts:
        if not (ROOT / rel).exists():
            errors.append(f"Missing business module: {rel}")

    if errors:
        print("VERIFICATION FAILED:")
        for e in errors:
            print("  -", e)
        return 1

    gd_count = len(list(ROOT.rglob("*.gd")))
    print(f"VERIFICATION PASSED: {gd_count} GDScript files, all 16 businesses & res:// references valid.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
