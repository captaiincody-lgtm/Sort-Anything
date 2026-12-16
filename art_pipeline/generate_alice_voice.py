#!/usr/bin/env python3
"""
Alice's little non-verbal voice sounds (source-filter synthesis: glottal pulses + breath noise
through vocal-tract formant resonators). Run from the project root:

    python3 art_pipeline/generate_alice_voice.py

Writes to assets/audio/:
  alice_sneeze_0.wav / alice_sneeze_1.wav : "hh-ah... hh-AH... tCHOO!" (two takes)
  alice_sigh.wav                          : tired, breathy exhale
  alice_yawn.wav                          : long inhale -> "aaahh-mm" yawn
  alice_giggle.wav                        : soft, quick "heh-heh" through her nose
"""
import os
import wave

import numpy as np
from scipy.signal import lfilter

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(BASE_DIR, "assets", "audio")
SR = 32000
RNG = np.random.default_rng(1806)


def save(name, x, peak=0.62):
    x = x / max(1e-9, np.max(np.abs(x))) * peak
    fade = int(SR * 0.012)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(AUDIO_DIR, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("wrote", name, f"{len(x) / SR:.2f}s")


def glottal(f0):
    """Band-limited-ish glottal pulse train following an f0 contour (array, Hz)."""
    phase = np.cumsum(f0 / SR) % 1.0
    # Rosenberg-like pulse: smooth rise, quicker fall, closed phase
    op = 0.6
    pulse = np.where(phase < op * 0.66, 0.5 * (1 - np.cos(np.pi * phase / (op * 0.66))),
                     np.where(phase < op, np.cos(np.pi / 2 * (phase - op * 0.66) / (op * 0.34)), 0.0))
    d = np.diff(pulse, prepend=0.0)  # derivative = lip radiation
    return d * 20.0


def resonator(x, f, bw):
    """Two-pole resonator with time-varying centre frequency (processed in short blocks)."""
    f = np.broadcast_to(np.asarray(f, dtype=float), x.shape)
    bw = np.broadcast_to(np.asarray(bw, dtype=float), x.shape)
    out = np.zeros_like(x)
    blk = 128
    zi = np.zeros(2)
    for s in range(0, len(x), blk):
        e = min(len(x), s + blk)
        fc = float(np.mean(f[s:e]))
        b = float(np.mean(bw[s:e]))
        r = np.exp(-np.pi * b / SR)
        th = 2 * np.pi * fc / SR
        a = [1.0, -2 * r * np.cos(th), r * r]
        g = (1 - r) * np.sqrt(1 - 2 * r * np.cos(2 * th) + r * r)
        y, zi = lfilter([g], a, x[s:e], zi=zi)
        out[s:e] = y
    return out


def tract(src, formants):
    """formants: list of (freq array/const, bw, gain). Parallel formant bank."""
    out = np.zeros_like(src)
    for f, bw, g in formants:
        out += g * resonator(src, f, bw)
    return out


def noise(n, lo=None, hi=None):
    w = RNG.standard_normal(n)
    if hi:
        w = lfilter([1 - np.exp(-2 * np.pi * hi / SR)], [1, -np.exp(-2 * np.pi * hi / SR)], w)
    if lo:
        w = w - lfilter([1 - np.exp(-2 * np.pi * lo / SR)], [1, -np.exp(-2 * np.pi * lo / SR)], w)
    return w


def env(t, pts):
    """Piecewise-linear envelope from [(time, value), ...]."""
    tt = [p[0] for p in pts]
    vv = [p[1] for p in pts]
    return np.interp(t, tt, vv)


def vowel(t, f1, f2, f3=2900.0):
    return [(f1, 90, 1.0), (f2, 120, 0.55), (f3, 180, 0.22), (3900, 260, 0.08)]


def sneeze(seed, pitch=1.0, tag="0"):
    global RNG
    RNG = np.random.default_rng(seed)
    dur = 1.75
    t = np.arange(int(SR * dur)) / SR
    # two building "hh-ah" inhales, then the burst
    f0 = env(t, [(0, 250), (0.18, 300), (0.32, 260), (0.55, 290), (0.8, 345), (0.98, 330), (1.08, 360), (1.25, 300), (1.6, 240)]) * pitch
    vib = 1 + 0.012 * np.sin(2 * np.pi * 5.5 * t)
    src = glottal(f0 * vib)
    voiced = env(t, [(0, 0), (0.07, 0), (0.14, 0.55), (0.3, 0.25), (0.38, 0), (0.52, 0), (0.6, 0.7), (0.92, 0.95), (0.99, 0.0),
                     (1.08, 0.0), (1.1, 1.0), (1.2, 0.7), (1.34, 0.0)])
    f1 = env(t, [(0, 750), (0.9, 820), (1.06, 820), (1.1, 330), (1.4, 300)])
    f2 = env(t, [(0, 1250), (0.9, 1300), (1.06, 1300), (1.1, 820), (1.4, 780)])
    v = tract(src * voiced, [(f1, 110, 1.0), (f2, 140, 0.55), (2850, 200, 0.2)])
    # breathy inhales (h) and the "tch" fricative burst + airy tail
    breath = noise(len(t), lo=600, hi=5000)
    inh = env(t, [(0, 0), (0.04, 0.5), (0.14, 0.25), (0.3, 0.1), (0.4, 0.0), (0.48, 0.6), (0.6, 0.35), (0.95, 0.12), (1.0, 0)])
    h = tract(breath, vowel(t, 800, 1300)) * inh * 0.6
    fric = noise(len(t), lo=2500, hi=9000)
    burst = env(t, [(0, 0), (1.06, 0), (1.075, 1.6), (1.12, 0.8), (1.2, 0.25), (1.5, 0.06), (1.7, 0)])
    ch = resonator(fric, 4200, 1800) * 1.0 + resonator(fric, 6800, 2400) * 0.6
    air = tract(noise(len(t), lo=300, hi=3000), vowel(t, 320, 800)) * env(t, [(0, 0), (1.12, 0), (1.18, 0.35), (1.6, 0.0)])
    x = v * 0.55 + h * 0.9 + ch * burst * 0.35 + air * 0.5
    save(f"alice_sneeze_{tag}.wav", x, peak=0.7)


def sigh():
    global RNG
    RNG = np.random.default_rng(77)
    dur = 1.35
    t = np.arange(int(SR * dur)) / SR
    f0 = env(t, [(0, 215), (0.3, 205), (0.9, 165), (1.35, 150)])
    src = glottal(f0) * env(t, [(0, 0), (0.12, 0.0), (0.25, 0.18), (0.6, 0.14), (1.0, 0.04), (1.3, 0)])
    breath = noise(len(t), lo=250, hi=4200) * env(t, [(0, 0), (0.06, 0.35), (0.2, 1.0), (0.7, 0.6), (1.2, 0.12), (1.35, 0)])
    form = vowel(t, env(t, [(0, 650), (1.3, 540)]), env(t, [(0, 1150), (1.3, 1050)]))
    x = tract(src + breath * 0.9, form)
    save("alice_sigh.wav", x, peak=0.45)


def yawn():
    global RNG
    RNG = np.random.default_rng(91)
    dur = 2.3
    t = np.arange(int(SR * dur)) / SR
    inhale = noise(len(t), lo=500, hi=5000) * env(t, [(0, 0), (0.1, 0.25), (0.6, 0.5), (0.85, 0.0)])
    f0 = env(t, [(0, 260), (0.85, 330), (1.2, 300), (1.75, 210), (2.2, 180)])
    src = glottal(f0 * (1 + 0.015 * np.sin(2 * np.pi * 4.2 * t)))
    voiced = env(t, [(0, 0), (0.82, 0), (0.95, 0.85), (1.5, 0.65), (1.85, 0.3), (2.05, 0.25), (2.25, 0)])
    f1 = env(t, [(0, 850), (1.6, 800), (1.85, 420), (2.3, 300)])   # "aaah" closing to "mm"
    f2 = env(t, [(0, 1250), (1.6, 1200), (1.85, 900), (2.3, 800)])
    x = tract(src * voiced, [(f1, 120, 1.0), (f2, 150, 0.5), (2800, 220, 0.18)])
    x += tract(inhale, vowel(t, 700, 1200)) * 0.7
    x += tract(noise(len(t), lo=300, hi=3500), vowel(t, 800, 1250)) * voiced * 0.25
    save("alice_yawn.wav", x, peak=0.5)


def giggle():
    global RNG
    RNG = np.random.default_rng(5)
    dur = 0.62
    t = np.arange(int(SR * dur)) / SR
    pulses = np.zeros_like(t)
    for k, (t0, a) in enumerate([(0.04, 1.0), (0.17, 0.85), (0.29, 0.65), (0.4, 0.4)]):
        pulses += a * np.exp(-((t - t0) / 0.035) ** 2)
    f0 = 330 + 60 * pulses
    src = glottal(f0) * pulses * 0.8
    br = noise(len(t), lo=900, hi=6000) * pulses * 0.5
    x = tract(src, [(560, 120, 1.0), (1750, 160, 0.45), (2900, 220, 0.2)]) + tract(br, vowel(t, 500, 1600)) * 0.8
    # mostly through the nose: gentle low-pass
    x = lfilter([0.35], [1, -0.65], x)
    save("alice_giggle.wav", x, peak=0.4)


if __name__ == "__main__":
    os.makedirs(AUDIO_DIR, exist_ok=True)
    sneeze(11, 1.0, "0")
    sneeze(29, 1.06, "1")
    sigh()
    yawn()
    giggle()
