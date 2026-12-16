#!/usr/bin/env python3
"""Generate aquarium sound effects. Fish textures are built with the meshes by reef.py."""
import math
import os
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AUDIO_DIR = ROOT / "assets" / "audio"
AUDIO_DIR.mkdir(parents=True, exist_ok=True)


def smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-6:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def write_wav(path: Path, samples, sr: int = 44100) -> None:
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        buf = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * 32767.0)))
            buf.extend(struct.pack("<h", v))
        wf.writeframes(bytes(buf))


def generate_water_drip_and_splash_sfx() -> None:
    sr = 44100
    rng = random.Random(20261214)

    # 3 crisp upward-chirping spherical bubble/droplet plink water drips!
    drip_specs = [
        ("water_drip_0.wav", 620.0, 1480.0, 0.14),
        ("water_drip_1.wav", 760.0, 1740.0, 0.12),
        ("water_drip_2.wav", 520.0, 1260.0, 0.16),
    ]
    for fname, f0, f1, dur in drip_specs:
        n = int(sr * dur)
        samps = []
        phase = 0.0
        for i in range(n):
            t = i / sr
            u = min(1.0, t / 0.055)
            freq = f0 + (f1 - f0) * (u ** 1.8)
            phase += 2.0 * math.pi * freq / sr
            env = math.exp(-t * 28.0) * smoothstep(0.0, 0.004, t)
            # Tiny secondary droplet echo
            t2 = t - 0.065
            echo = 0.0
            if t2 > 0.0:
                echo = math.sin(2.0 * math.pi * (f1 * 1.18) * t2) * math.exp(-t2 * 45.0) * 0.24
            samps.append((math.sin(phase) * 0.55 + echo) * env)
        write_wav(AUDIO_DIR / fname, samps, sr)

    # Delightful, rich multi-stage plunge water splash ("water_splash_in.wav")!
    dur = 1.05
    n = int(sr * dur)
    samps = []
    lp1 = 0.0
    lp2 = 0.0
    bub_phases = [0.0] * 6
    bub_starts = [0.06, 0.13, 0.21, 0.30, 0.42, 0.56]
    bub_freqs = [290.0, 410.0, 520.0, 360.0, 640.0, 780.0]
    for i in range(n):
        t = i / sr
        wn = rng.uniform(-1.0, 1.0)
        # Initial deep cavity plunge thump (0..0.18s)
        thump = math.sin(2.0 * math.pi * (95.0 * math.exp(-t * 4.5)) * t) * math.exp(-t * 11.0) * 0.55
        # Band-filtered foamy water spray crest (peaks around 0.09s, decays smoothly)
        lp1 += (wn - lp1) * (0.28 if t < 0.25 else 0.14)
        lp2 += (lp1 - lp2) * 0.04
        band = lp1 - lp2
        spray_env = smoothstep(0.0, 0.035, t) * (0.65 * math.exp(-t * 4.2) + 0.35 * math.exp(-max(0.0, t - 0.16) * 5.0))
        # Joyful rising bubble-plink chorus!
        bubs = 0.0
        for bi in range(6):
            bt = t - bub_starts[bi]
            if 0.0 < bt < 0.14:
                bu = min(1.0, bt / 0.08)
                bf = bub_freqs[bi] * (1.0 + 0.95 * (bu ** 1.7))
                bub_phases[bi] += 2.0 * math.pi * bf / sr
                bubs += math.sin(bub_phases[bi]) * math.exp(-bt * 24.0) * 0.18
        val = (thump + band * spray_env * 0.95 + bubs) * 0.82
        samps.append(max(-0.98, min(0.98, val)))
    write_wav(AUDIO_DIR / "water_splash_in.wav", samps, sr)


def main() -> None:
    generate_water_drip_and_splash_sfx()
    print(f"Generated water effects in {AUDIO_DIR}. Run reef.py in Blender to build fish and textures.")


if __name__ == "__main__":
    main()
