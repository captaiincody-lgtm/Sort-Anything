#!/usr/bin/env python3
"""
Additional Tactile Foley & Bedroom Atmosphere Audio Generator for Sort Anything!
Generates:
  - candy_eat_crunch.wav : wrapper crinkle + 3 crisp chocolate-caramel bites!
  - happy_sigh.wav       : warm, cozy, soft ANDROGYNOUS happy sigh ("mmm... ahh")
  - thunder_rumble.wav   : sudden distant Halloween lightning crack + rolling muffled thunder
  - candy_drop.wav       : gentle tactile click-thud when placing candy onto floor/pile
  - hand_scoop.wav       : satisfying cascading scoop of a whole candy pile into cupped hands
  - rat_pat.wav          : gentle head-pat thump + delighted chirpy rat squeak!
"""

import os
import math
import wave
import struct
import random

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(BASE_DIR, "assets", "audio")
os.makedirs(AUDIO_DIR, exist_ok=True)

SR = 22050


def save_wav(filename, samples, sr=SR):
    path = os.path.join(AUDIO_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(v * 32767.0)))
        wf.writeframes(bytes(frames))


def make_candy_eat_crunch():
    """Wrapper crinkle + 3 crisp, satisfying chocolate-bar crunch bites (~1.15s)."""
    dur = 1.15
    n = int(SR * dur)
    rng = random.Random(401)
    out = [0.0] * n

    # Opening foil wrapper crinkle (0.0 .. 0.22s)
    prev = 0.0
    for i in range(int(0.24 * SR)):
        t = i / SR
        env = math.sin(min(1.0, t / 0.22) * math.pi)
        w = rng.uniform(-1.0, 1.0)
        hp = w - prev * 0.72
        prev = w
        out[i] += hp * env * 0.28

    # Three distinct crunchy bites at 0.22s, 0.52s, 0.80s!
    for b_idx, start_s in enumerate((0.22, 0.52, 0.80)):
        start_i = int(start_s * SR)
        bite_n = int(0.24 * SR)
        lp = 0.0
        for j in range(bite_n):
            idx = start_i + j
            if idx >= n:
                break
            jt = j / SR
            # Crisp snap + granular chew bursts
            snap = math.exp(-jt * 38.0) * 0.85
            chew = math.exp(-abs(jt - 0.09) * 32.0) * 0.50 + math.exp(-abs(jt - 0.16) * 36.0) * 0.35
            raw = rng.uniform(-1.0, 1.0)
            # Band-shaped crunch texture
            lp += (raw - lp) * 0.38
            bp = raw - lp * 0.5
            # Low jaw-chomp thump
            thump = math.sin(2.0 * math.pi * (125.0 + b_idx * 12.0) * jt) * math.exp(-jt * 30.0) * 0.35
            out[idx] += (bp * (snap + chew) * 0.78 + thump) * 0.85

    save_wav("candy_eat_crunch.wav", out)


def make_androgynous_happy_sigh():
    """Warm, cozy, natural androgynous pleased hum + relaxed airy sigh (~0.95s).
    Uses a neutral mid-range fundamental (~178 Hz -> 148 Hz, right between alto & tenor)
    filtered through soft vocal formants + gentle breath exhalation."""
    dur = 0.95
    n = int(SR * dur)
    rng = random.Random(402)
    out = [0.0] * n

    # Soft breathy bandpass filter state
    b_lp1, b_lp2 = 0.0, 0.0
    phase = 0.0
    for i in range(n):
        t = i / SR

        # Part 1: gentle warm "mmm..." (0.0 .. 0.32s) flowing seamlessly into relaxed "...ahh" sigh (0.28 .. 0.90s)
        hum_env = math.sin(min(1.0, t / 0.34) * math.pi) if t < 0.34 else 0.0
        sigh_t = max(0.0, t - 0.24)
        sigh_env = (min(1.0, sigh_t / 0.09) * math.exp(-sigh_t * 3.6)) if t >= 0.24 else 0.0

        # Neutral androgynous pitch contour: gentle warm rise then relaxed downward sigh
        if t < 0.28:
            f0 = 172.0 + 18.0 * math.sin((t / 0.28) * math.pi)
        else:
            u = min(1.0, (t - 0.28) / 0.62)
            f0 = 186.0 - 44.0 * (u ** 0.75)

        phase += 2.0 * math.pi * f0 / SR

        # Soft vocal harmonics shaped for neutral warm "mm" -> open "ah"
        hum_sig = (
            0.55 * math.sin(phase)
            + 0.22 * math.sin(phase * 2.0)
            + 0.08 * math.sin(phase * 3.0)
        )
        # Open vowel formants (F1 ~ 620Hz, F2 ~ 1280Hz — neutral & cozy!)
        ah_sig = (
            0.40 * math.sin(phase)
            + 0.30 * math.sin(phase * 2.0)
            + 0.22 * math.sin(phase * 3.0)
            + 0.14 * math.sin(phase * 4.0)
            + 0.06 * math.sin(phase * 6.0)
        )

        # Gentle airy breath exhalation noise (warm filtered pink-ish air)
        wn = rng.uniform(-1.0, 1.0)
        b_lp1 += (wn - b_lp1) * 0.22
        b_lp2 += (b_lp1 - b_lp2) * 0.08
        breath = (b_lp1 - b_lp2) * 1.4

        sig = hum_sig * hum_env * 0.34 + ah_sig * sigh_env * 0.28 + breath * sigh_env * 0.36
        out[i] = sig * 0.92

    save_wav("happy_sigh.wav", out)


def make_thunder_rumble():
    """Distant muffled Halloween lightning crack + rolling deep bedroom-window thunder (~2.4s)."""
    dur = 2.4
    n = int(SR * dur)
    rng = random.Random(403)
    out = [0.0] * n
    lp1, lp2 = 0.0, 0.0
    for i in range(n):
        t = i / SR
        wn = rng.uniform(-1.0, 1.0)
        lp1 += (wn - lp1) * 0.06
        lp2 += (lp1 - lp2) * 0.025
        # Initial distant crack + rolling double rumble
        crack = wn * math.exp(-t * 14.0) * 0.28
        roll = (
            math.exp(-abs(t - 0.35) * 2.4) * 0.85
            + math.exp(-abs(t - 1.05) * 2.0) * 0.65
            + math.exp(-abs(t - 1.65) * 2.6) * 0.42
        )
        sub = math.sin(2.0 * math.pi * (46.0 + 12.0 * math.sin(t * 3.1)) * t) * roll * 0.22
        out[i] = (crack + lp2 * 2.4 * roll + sub) * 0.72
    save_wav("thunder_rumble.wav", out)


def make_candy_drop():
    """Soft tactile click-thud when gently placing a piece of candy onto the floor/pile."""
    dur = 0.11
    n = int(SR * dur)
    rng = random.Random(404)
    out = []
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 42.0)
        thock = math.sin(2.0 * math.pi * (240.0 - 95.0 * min(1.0, t * 14.0)) * t) * 0.65
        click = rng.uniform(-1.0, 1.0) * math.exp(-t * 110.0) * 0.25
        out.append((thock * env + click) * 0.78)
    save_wav("candy_drop.wav", out)


def make_hand_scoop():
    """Ultra-satisfying sweeping scoop of a pure candy pile into both cupped hands!"""
    dur = 0.36
    n = int(SR * dur)
    rng = random.Random(405)
    out = [0.0] * n
    # Soft swoosh
    prev = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(min(1.0, t / dur) * math.pi)
        w = rng.uniform(-1.0, 1.0)
        hp = w - prev * 0.55
        prev = w
        out[i] += hp * env * 0.16
    # Rising cascade of cheerful candy clicks
    for k in range(12):
        st = int((0.02 + k * 0.022) * SR)
        f = 480.0 + k * 58.0 + rng.uniform(-15.0, 15.0)
        for j in range(int(0.05 * SR)):
            idx = st + j
            if idx < n:
                jt = j / SR
                out[idx] += math.sin(2.0 * math.pi * f * jt) * math.exp(-jt * 55.0) * 0.20
    save_wav("hand_scoop.wav", out)


def make_rat_pat():
    """Gentle head-pat thump + delighted double-chirp happy rat squeak!"""
    dur = 0.42
    n = int(SR * dur)
    out = [0.0] * n
    # Soft pat at 0.02s
    for i in range(int(0.08 * SR)):
        t = i / SR
        out[i] += math.sin(2.0 * math.pi * 150.0 * t) * math.exp(-t * 50.0) * 0.42
    # Two happy rising chirps at 0.10s and 0.22s
    for c_start, base_f in ((0.10, 1350.0), (0.22, 1580.0)):
        st = int(c_start * SR)
        ph = 0.0
        for j in range(int(0.11 * SR)):
            idx = st + j
            if idx >= n:
                break
            jt = j / SR
            env = min(1.0, jt / 0.01) * math.exp(-jt * 24.0)
            freq = base_f + 420.0 * math.sin((jt / 0.11) * math.pi)
            ph += 2.0 * math.pi * freq / SR
            out[idx] += (math.sin(ph) * 0.65 + math.sin(ph * 2.0) * 0.18) * env * 0.48
    save_wav("rat_pat.wav", out)


if __name__ == "__main__":
    make_candy_eat_crunch()
    make_androgynous_happy_sigh()
    make_thunder_rumble()
    make_candy_drop()
    make_hand_scoop()
    make_rat_pat()
    print("[OK] Generated 6 new bedroom foley WAVs (eat crunch, androgynous happy sigh, thunder, drop, scoop, rat pat)!")
