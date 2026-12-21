"""
Pure-Python grounded real-world ambient audio generator for Mom's House (Pass B):
  - moms_exterior_wind.wav      (12s seamless autumn breeze & distant suburban stillness)
  - moms_interior_stillness.wav (12s seamless quiet room tone + faint 60Hz fridge hum)
  - moms_porch_motif.wav        (16s seamless sparse solo felt-piano chord progression for Front Porch finale)
  - dumpster_thud.wav           (heavy metallic dumpster lid clank + soft trash bag thud)
"""

import array
import math
import os
import random
import wave

OUT_DIR = "/home/antigravity/captaiincody-lgtm/Sort-Anything/assets/audio/moms_house"
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050


def save_wav(filename, samples):
    pcm = array.array("h", (int(max(-0.98, min(0.98, s)) * 32767.0) for s in samples))
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"Wrote {path} ({os.path.getsize(path)} bytes)")


def crossfade_loop(samples, fade_sec=0.5):
    fn = int(fade_sec * SR)
    total = len(samples)
    out = samples[:total - fn]
    for i in range(fn):
        a = i / float(fn)
        out[i] = samples[i] * a + samples[total - fn + i] * (1.0 - a)
    return out


def gen_exterior_wind():
    rng = random.Random(20261)
    n = int(12.5 * SR)
    lp1 = 0.0
    lp2 = 0.0
    out = [0.0] * n
    for i in range(n):
        t = i / float(SR)
        x = rng.uniform(-1.0, 1.0)
        lp1 += (x - lp1) * 0.045
        lp2 += (lp1 - lp2) * 0.045
        gust = 0.45 + 0.35 * math.sin(2.0 * math.pi * t / 6.0) + 0.20 * math.sin(2.0 * math.pi * t / 4.0 + 1.1)
        hum = 0.012 * math.sin(2.0 * math.pi * 74.0 * t)
        out[i] = lp2 * gust * 1.15 + hum
    save_wav("moms_exterior_wind.wav", crossfade_loop(out, 0.5))


def gen_interior_stillness():
    rng = random.Random(20262)
    n = int(12.5 * SR)
    lp = 0.0
    out = [0.0] * n
    for i in range(n):
        t = i / float(SR)
        lp += (rng.uniform(-1.0, 1.0) - lp) * 0.03
        mod = 0.92 + 0.08 * math.sin(2.0 * math.pi * 0.25 * t)
        fridge = (
            0.032 * math.sin(2.0 * math.pi * 60.0 * t)
            + 0.018 * math.sin(2.0 * math.pi * 120.0 * t)
            + 0.006 * math.sin(2.0 * math.pi * 180.0 * t)
        ) * mod
        out[i] = lp * 0.22 + fridge
    save_wav("moms_interior_stillness.wav", crossfade_loop(out, 0.5))


def gen_porch_motif():
    dur = 16.0
    n = int(dur * SR)
    out = [0.0] * n
    notes = [
        (0.0, 146.83, 0.18, 3.8), (0.15, 220.00, 0.12, 3.5), (1.1, 277.18, 0.10, 3.2), (2.2, 369.99, 0.11, 3.4),
        (4.0, 123.47, 0.18, 3.8), (4.2, 185.00, 0.12, 3.5), (5.3, 220.00, 0.10, 3.2), (6.4, 293.66, 0.11, 3.4),
        (8.0, 98.00, 0.19, 3.8), (8.2, 146.83, 0.12, 3.5), (9.4, 185.00, 0.10, 3.2), (10.5, 246.94, 0.11, 3.4),
        (12.0, 110.00, 0.18, 3.6), (12.2, 164.81, 0.12, 3.4), (13.3, 293.66, 0.10, 2.4), (14.5, 277.18, 0.09, 2.2),
    ]
    for start, freq, amp, decay in notes:
        i0 = int(start * SR)
        length = min(n - i0, int((decay + 0.4) * SR))
        w1 = 2.0 * math.pi * freq
        w2 = 2.0 * w1
        w3 = 3.0 * w1
        k_dec = 2.6 / decay
        for j in range(length):
            t = j / float(SR)
            env = (1.0 - math.exp(-t * 45.0)) * math.exp(-t * k_dec)
            tone = (
                math.sin(w1 * t)
                + 0.22 * math.sin(w2 * t) * math.exp(-t * 2.5)
                + 0.06 * math.sin(w3 * t) * math.exp(-t * 4.5)
            )
            out[i0 + j] += tone * env * amp
    save_wav("moms_porch_motif.wav", out)


def gen_dumpster_thud():
    rng = random.Random(20263)
    n = int(0.65 * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / float(SR)
        thud = math.sin(2.0 * math.pi * (82.0 * math.exp(-t * 8.0) + 34.0) * t) * math.exp(-t * 11.0) * 0.55
        clank = 0.0
        if t >= 0.14:
            ct = t - 0.14
            clank = (
                math.sin(2.0 * math.pi * 240.0 * ct) * 0.22
                + math.sin(2.0 * math.pi * 415.0 * ct) * 0.14
                + rng.uniform(-0.08, 0.08)
            ) * math.exp(-ct * 16.0)
        out[i] = thud + clank
    save_wav("dumpster_thud.wav", out)


if __name__ == "__main__":
    gen_exterior_wind()
    gen_interior_stillness()
    gen_porch_motif()
    gen_dumpster_thud()
    print("All Mom's House Pass B audio generated!")
