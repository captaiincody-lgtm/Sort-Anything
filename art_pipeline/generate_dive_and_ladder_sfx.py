"""Diving-board boing, board creak, big dive splash and ladder rung clanks for the aquarium.
Run: python3 art_pipeline/generate_dive_and_ladder_sfx.py   (needs numpy)"""
from pathlib import Path
import wave
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(7)


def write(name, x):
    x = x / max(1e-6, np.max(np.abs(x))) * 0.9
    with wave.open(str(OUT / f"{name}.wav"), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc); y[i] = acc
    return y


def boing():
    t = t_of(1.25)
    # plank thunk
    thunk = np.sin(2 * np.pi * 95 * t) * np.exp(-t * 28) + lowpass(rng.normal(0, 1, t.size), 0.08) * np.exp(-t * 40) * 0.6
    # springy twang: pitch drops and wobbles while decaying
    f = 150 + 70 * np.exp(-t * 6) + 9 * np.sin(2 * np.pi * 7.5 * t) * np.exp(-t * 2.2)
    ph = 2 * np.pi * np.cumsum(f) / SR
    twang = (np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.12 * np.sin(3.01 * ph)) * np.exp(-t * 3.2) * (1 - np.exp(-t * 300))
    write("diving_board_boing", thunk * 0.8 + twang)


def creak():
    t = t_of(0.42)
    f = 210 + 60 * np.sin(2 * np.pi * 2.2 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    grain = (np.sin(ph) > 0.92).astype(float)  # stick-slip pulses
    x = lowpass(grain, 0.25) * np.sin(np.pi * t / t[-1]) ** 0.7
    x += lowpass(rng.normal(0, 1, t.size), 0.05) * 0.15 * np.sin(np.pi * t / t[-1])
    write("diving_board_creak", x)


def big_splash():
    t = t_of(1.6)
    n = rng.normal(0, 1, t.size)
    body = lowpass(n, 0.18) * np.exp(-t * 3.0) * (1 - np.exp(-t * 90))
    crash = (n - lowpass(n, 0.3)) * np.exp(-t * 7.0) * 0.6
    bub = np.zeros_like(t)
    for _ in range(26):
        s = rng.uniform(0.12, 1.3); i = int(s * SR); d = int(0.05 * SR)
        if i + d >= t.size: continue
        tt = np.arange(d) / SR; f0 = rng.uniform(380, 950)
        bub[i:i + d] += np.sin(2 * np.pi * (f0 + 2600 * tt) * tt) * np.exp(-tt * 70) * rng.uniform(0.15, 0.4) * np.exp(-s * 1.4)
    write("dive_splash_big", body + crash + bub)


def rungs():
    for k, base in enumerate([612, 668, 590]):
        t = t_of(0.32)
        parts = [(1.0, 1.0, 26), (2.76, 0.5, 34), (5.40, 0.28, 46), (8.93, 0.12, 60)]
        x = sum(a * np.sin(2 * np.pi * base * r * t) * np.exp(-t * d) for r, a, d in parts)
        x += lowpass(rng.normal(0, 1, t.size), 0.4) * np.exp(-t * 160) * 0.8  # hand/shoe contact
        write(f"ladder_rung_{k}", x)


if __name__ == "__main__":
    boing(); creak(); big_splash(); rungs()
    print("wrote diving board, splash and ladder sfx")
