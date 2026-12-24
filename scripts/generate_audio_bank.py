#!/usr/bin/env python3
"""
Synthesizes an original, 100% CC0 multi-biome ambient soundscape and tactile SFX
WAV bank (pure Python stdlib, zero external dependencies) so every biome has
distinct audio atmosphere and every business interaction has crisp feedback.
"""

import argparse
import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050


def write_wav_mono(path: Path, samples: list[float]) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        buf = bytearray(len(samples) * 2)
        for i, s in enumerate(samples):
            clamped = max(-0.98, min(0.98, s))
            struct.pack_into("<h", buf, i * 2, int(clamped * 32767.0))
        wf.writeframes(buf)
    return path.stat().st_size


def synth_biome_ambience(biome: str, duration_sec: float = 28.0) -> list[float]:
    rng = random.Random(hash(biome) & 0xFFFFFFFF)
    n = int(SAMPLE_RATE * duration_sec)
    out = [0.0] * n
    lp = 0.0

    # Per-biome acoustic profile (low-pass alpha, base drone Hz, modulation Hz)
    profiles = {
        "downtown": (0.04, 62.0, 0.25),
        "neon_strip": (0.06, 110.0, 1.80),
        "coastal": (0.025, 45.0, 0.14),
        "industrial_port": (0.035, 52.0, 0.08),
        "desert_highway": (0.02, 74.0, 0.18),
        "pine_mountains": (0.03, 96.0, 0.32),
        "old_town": (0.05, 82.0, 0.22),
        "underground": (0.018, 42.0, 0.09),
    }
    alpha, base_hz, mod_hz = profiles.get(biome, (0.03, 60.0, 0.2))

    for i in range(n):
        t = i / SAMPLE_RATE
        white = rng.uniform(-1.0, 1.0)
        lp = lp + alpha * (white - lp)
        swell = 0.55 + 0.45 * math.sin(2.0 * math.pi * mod_hz * t)
        drone = 0.14 * math.sin(2.0 * math.pi * base_hz * t)
        harmonic = 0.05 * math.sin(2.0 * math.pi * (base_hz * 1.5) * t)
        # Smooth loop crossfade at edges
        env = 1.0
        fade = int(SAMPLE_RATE * 0.5)
        if i < fade:
            env = i / fade
        elif i > n - fade:
            env = (n - i) / fade
        out[i] = (lp * 0.55 * swell + drone + harmonic) * env
    return out


def synth_sfx(kind: str) -> list[float]:
    rng = random.Random(hash(kind) & 0xFFFFFFFF)
    if kind == "cash_register":
        dur = 0.55
        n = int(SAMPLE_RATE * dur)
        return [
            (
                0.35 * math.sin(2.0 * math.pi * 1567.98 * (i / SAMPLE_RATE))
                + 0.25 * math.sin(2.0 * math.pi * 2093.0 * (i / SAMPLE_RATE))
            )
            * math.exp(-5.5 * (i / SAMPLE_RATE))
            for i in range(n)
        ]
    if kind == "scanner_beep":
        dur = 0.14
        n = int(SAMPLE_RATE * dur)
        return [0.35 * math.sin(2.0 * math.pi * 2450.0 * (i / SAMPLE_RATE)) for i in range(n)]
    if kind == "pallet_drop":
        dur = 0.32
        n = int(SAMPLE_RATE * dur)
        return [
            (0.5 * math.sin(2.0 * math.pi * 78.0 * (i / SAMPLE_RATE)) + 0.3 * rng.uniform(-1.0, 1.0))
            * math.exp(-11.0 * (i / SAMPLE_RATE))
            for i in range(n)
        ]
    # ui_click / footstep default
    dur = 0.08
    n = int(SAMPLE_RATE * dur)
    freq = 680.0 if kind == "ui_click" else 140.0
    return [
        0.3 * math.sin(2.0 * math.pi * freq * (i / SAMPLE_RATE)) * math.exp(-28.0 * (i / SAMPLE_RATE))
        for i in range(n)
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate CC0 Biome Audio & SFX Bank")
    parser.add_argument("--out", default="assets/audio/generated", help="Audio output folder")
    parser.add_argument("--ambience-sec", type=float, default=28.0, help="Seconds per biome loop")
    args = parser.parse_args()

    out_root = Path(args.out)
    biomes = [
        "downtown",
        "neon_strip",
        "coastal",
        "industrial_port",
        "desert_highway",
        "pine_mountains",
        "old_town",
        "underground",
    ]
    total_bytes = 0
    for b in biomes:
        samples = synth_biome_ambience(b, args.ambience_sec)
        total_bytes += write_wav_mono(out_root / "biomes" / f"{b}_ambience.wav", samples)

    for sfx in ("cash_register", "scanner_beep", "pallet_drop", "ui_click", "footstep"):
        total_bytes += write_wav_mono(out_root / "sfx" / f"{sfx}.wav", synth_sfx(sfx))

    print(f"[generate_audio_bank] Generated {total_bytes / (1024 * 1024):.2f} MB CC0 audio in {out_root}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
