"""Grandma White's parlour: a music-box tea-party waltz and button sounds.
Run: python3 art_pipeline/generate_parlour_audio.py   (numpy; ffmpeg for the .ogg)"""
from pathlib import Path
import subprocess, wave
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(1865)


def write(name, x, peak=0.9):
    x = x / max(1e-6, np.max(np.abs(x))) * peak
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    return path


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def hp(x, a=0.85):
    y = np.zeros_like(x); prev_x = prev_y = 0.0
    for i, v in enumerate(x):
        prev_y = a * (prev_y + v - prev_x); prev_x = v; y[i] = prev_y
    return y


def bell(f, dur, amp=1.0, decay=3.0):
    t = t_of(dur)
    parts = [(1, 1.0, 1.0), (2.0, .45, 1.6), (3.01, .25, 2.3), (4.17, .12, 3.2), (5.43, .06, 4.0)]
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * decay * d) for r, a, d in parts)
    return amp * x * (1 - np.exp(-t * 900))


def waltz():
    # F major music box, 3/4 at 112 bpm, 32 bars, loops cleanly.
    bpm, bars = 112, 32
    beat = 60 / bpm
    total = bars * 3 * beat
    out = np.zeros(int(total * SR) + SR * 3)
    def note(n):  # MIDI to Hz
        return 440 * 2 ** ((n - 69) / 12)
    F, Bb, C, Dm, Gm = 65, 70, 72, 74, 67
    prog = [F, F, Bb, F, C, C, F, F, Dm, Dm, Gm, C, F, Bb, C, F] * 2
    tunes = [
        [77, 76, 77, 81, 79, 77], [76, 77, 79, 72, 0, 0], [74, 76, 77, 79, 81, 82], [81, 0, 79, 77, 0, 0],
        [79, 81, 79, 76, 74, 72], [74, 76, 77, 79, 0, 0], [81, 79, 77, 76, 77, 79], [77, 0, 0, 72, 74, 76],
        [77, 81, 84, 81, 77, 74], [74, 77, 81, 0, 79, 77], [79, 82, 86, 82, 79, 74], [76, 79, 84, 0, 82, 79],
        [81, 79, 77, 76, 74, 72], [74, 82, 81, 79, 77, 76], [77, 79, 76, 72, 74, 76], [77, 0, 0, 0, 0, 0],
    ]
    for b in range(bars):
        t0 = b * 3 * beat
        root = prog[b]
        # oom-pah-pah in the bass, a soft chord on beats 2 and 3
        chord = [root, root + (3 if root in (Dm, Gm) else 4), root + 7]
        pos = int(t0 * SR); seg = bell(note(root - 12), 1.6, .55, 1.8); out[pos:pos + seg.size] += seg
        for k in (1, 2):
            pos = int((t0 + k * beat) * SR)
            for n in chord:
                seg = bell(note(n), 1.0, .16, 3.0); out[pos:pos + seg.size] += seg
        mel = tunes[b % 16]
        for k, n in enumerate(mel):
            if n == 0:
                continue
            pos = int((t0 + k * beat / 2) * SR)
            seg = bell(note(n + 12), 1.3, .5, 2.4); out[pos:pos + seg.size] += seg
    # gentle room: a few short echoes
    y = out.copy()
    for d, g in [(0.031, .3), (0.067, .22), (0.113, .16), (0.19, .1)]:
        k = int(d * SR); y[k:] += out[:-k] * g
    n = int(total * SR)
    tail = y[n:n + SR * 3]
    y = y[:n]; y[:tail.size] += tail  # wrap the ringing tail into the start for a seamless loop
    wav = write("bgm_parlour_waltz", y, .75)
    ogg = OUT / "bgm_parlour_waltz.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
    wav.unlink()


def sfx():
    for k, f in enumerate([2600, 3100, 2300]):
        t = t_of(0.06)
        x = np.sin(2 * np.pi * f * t) * np.exp(-t * 120) + hp(rng.normal(0, 1, t.size)) * np.exp(-t * 300) * .6
        write(f"button_click_{k}", x)
    for k, f in enumerate([1760, 2093, 2349]):
        t = t_of(0.35)
        x = bell(f, .35, 1, 7) + hp(rng.normal(0, 1, t.size)) * np.exp(-t * 200) * .3
        write(f"button_plink_{k}", x)
    t = t_of(0.9)
    x = np.zeros_like(t)
    for _ in range(70):
        s = rng.uniform(0, .75); i = int(s * SR); d = int(.04 * SR)
        tt = np.arange(d) / SR
        x[i:i + d] += np.sin(2 * np.pi * rng.uniform(1800, 3600) * tt) * np.exp(-tt * 140) * rng.uniform(.2, .7)
    write("button_rattle", x)
    t = t_of(1.5)
    x = np.zeros_like(t)
    for _ in range(140):
        s = rng.uniform(0.1, 1.3); i = int(s * SR); d = int(.05 * SR)
        tt = np.arange(d) / SR
        x[i:i + d] += np.sin(2 * np.pi * rng.uniform(1500, 3800) * tt) * np.exp(-tt * 110) * rng.uniform(.2, .6)
    x += (np.sin(2 * np.pi * 410 * t) + .5 * np.sin(2 * np.pi * 1130 * t)) * np.exp(-t * 4) * .35  # the tin rings
    write("tin_pour", x)
    # giant_grow: a cartoon stretch: rising wobble then a deep soft boom
    t = t_of(1.6)
    f = 120 + 500 * (t / 1.6) ** 1.5 + 30 * np.sin(2 * np.pi * 9 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    rise = np.sin(ph) * np.minimum(1, t * 3) * np.exp(-np.maximum(0, t - 1.1) * 12)
    boom = np.sin(2 * np.pi * (55 - 15 * (t - 1.1)) * (t - 1.1)) * np.exp(-np.maximum(0, t - 1.1) * 5) * (t > 1.1)
    write("giant_grow", rise * .5 + boom)
    # clock_chime: three bell strokes
    t = t_of(3.0)
    x = np.zeros_like(t)
    for k, f in enumerate([659, 523, 587]):
        seg = bell(f, 2.0, 1, 1.4); i = int(k * .55 * SR); x[i:i + seg.size] += seg[:x.size - i]
    write("clock_chime", x)


if __name__ == "__main__":
    sfx(); waltz(); print("parlour audio written")
