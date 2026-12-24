# Empire Sim 3D — Block 1 (Core Engine, 8-Biome Streamer & 500+ MB Android APK CI)

## How to Build Your 500+ MB Android APK (Zero Local PC Required)
1. Create a new **public** GitHub repository (free unlimited GitHub Actions minutes).
2. Extract `block1_core_engine_and_ci.zip` and upload/push all files (including `.github/workflows/build-apk.yml` and `android/dev.keystore`) to the `main` branch.
3. Open the **Actions** tab → **Build Native Android APK (500+ MB Multi-Biome)** runs automatically.
4. Once green, open **Releases** and download `EmpireSim3D.apk` directly to your Android phone and install.

## What Block 1 Delivers
- **Engine**: Godot 4.7.2 (`gl_compatibility` GLES3, ASTC VRAM compression, 30 FPS default / 60 FPS toggle, `<450 MB` active RAM streaming).
- **8 Seamless Biomes**: Downtown Commercial Core, Neon Nightlife Strip, Coastal Beachfront & Boardwalk, Industrial Port & Docks, Desert Highway & Badlands, Pine Forest & Alpine Mountains, Old Town Brick Quarter, and Subterranean Vaults & Sewers.
- **500+ MB Real CC0 Content Pack**: Fetched automatically on GitHub Actions by `scripts/fetch_assets.py` (Poly Haven CC0 2K PBR textures, 2K HDRIs, and 3D glTF models) + `scripts/generate_audio_bank.py` (8 layered biome ambient soundscapes + tactile SFX). CI enforces `APK >= 500 MB` and `apksigner verify`.
- **Core Simulation Kernel**: `int64` cent ledger, 24-real-min/day clock + Sleep-to-Next-Day, atomic `.tmp -> .bak` save on Android pause, verified NHPP arrival / Logistic WTP / worker congestion math, and playable Business #1 (Corner Grocery & Supermarket) with 5-tier physical expansion, pallet ordering, and auto-restock staff.

## Credits & Licensing
- Engine: Godot Engine (MIT License).
- 3D Assets, PBR Textures & HDRIs: Poly Haven (https://polyhaven.com), free and CC0.
