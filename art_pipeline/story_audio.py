"""Sounds for the story layer and Dad's garage, all synthesized.
Run: python3 art_pipeline/story_audio.py   (numpy; ffmpeg for the garage room tone .ogg)"""
from pathlib import Path
import subprocess, wave
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(504)


def write(name, x, peak=0.9):
    x = np.asarray(x, dtype=float)
    x = x / max(1e-6, np.max(np.abs(x))) * peak
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", name)
    return path


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def env(n, a, r):
    e = np.ones(n)
    na, nr = int(a * SR), int(r * SR)
    if na: e[:na] = np.linspace(0, 1, na)
    if nr: e[-nr:] *= np.linspace(1, 0, nr)
    return e


def lp(x, k=8):
    """Cheap low-pass: moving average."""
    return np.convolve(x, np.ones(k) / k, mode="same")


def hp(x, k=8):
    return x - lp(x, k)


def mix(*parts):
    n = max(p.size for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:p.size] += p
    return out


def place(total, part, at):
    out = np.zeros(int(total * SR))
    i = int(at * SR)
    j = min(out.size, i + part.size)
    out[i:j] += part[:j - i]
    return out


def ping(f, dur, decay=8., partials=((1, 1.), (2.76, .4), (5.4, .2))):
    t = t_of(dur)
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * decay * (1 + m * .3)) for m, a in partials)


def clank(f, dur=.5):
    """A struck steel tool: inharmonic partials plus a noisy attack."""
    t = t_of(dur)
    tone = sum(a * np.sin(2 * np.pi * f * m * t + rng.uniform(0, 6)) * np.exp(-t * (9 + m * 5))
               for m, a in ((1, 1.), (2.32, .7), (4.25, .45), (6.63, .3), (9.1, .2)))
    hit = rng.uniform(-1, 1, t.size) * np.exp(-t * 90)
    return tone + hp(hit, 4) * .6


# ── phone ──────────────────────────────────────────────────────────────────
def phone_ring():
    """Two buzzes of the vibration motor under a soft two-tone ring, ~2.4 s, loops cleanly."""
    total = 2.4
    out = np.zeros(int(total * SR))
    for start in (0.0, 0.5):
        t = t_of(.38)
        buzz = np.sign(np.sin(2 * np.pi * 172 * t)) * .3 + rng.uniform(-1, 1, t.size) * .15
        buzz = lp(buzz, 6) * env(t.size, .01, .05) * (0.8 + .2 * np.sin(2 * np.pi * 23 * t))
        out += place(total, buzz, start)
    for k, start in enumerate(np.arange(0.05, 1.1, 0.07)):
        f = 1318 if k % 2 == 0 else 1568
        out += place(total, ping(f, .12, 30, ((1, 1.), (2, .25))) * .35, start)
    return out


def phone_answer():
    t = t_of(.25)
    return ping(880, .25, 18) * .5 + place(.25, ping(1320, .18, 18) * .5, .07)


def phone_end():
    return mix(ping(660, .35, 10) * .5, place(.35, ping(440, .3, 10) * .5, .12))


def text_chime():
    return mix(ping(1568, .5, 9) * .5, place(.6, ping(2093, .45, 9) * .45, .1))


# ── keypad, key, cabinet ────────────────────────────────────────────────────
def keypad_beep():
    t = t_of(.09)
    return np.sin(2 * np.pi * 1975 * t) * env(t.size, .002, .03)


def keypad_ok():
    t = t_of(.5)
    a = np.sin(2 * np.pi * 1760 * t) * env(t.size, .002, .05) * (t < .12)
    b = np.sin(2 * np.pi * 2349 * t) * env(t.size, .002, .1) * (t > .14) * (t < .32)
    clunk = place(.5, clank(110, .3) * .8, .34)
    return a + b + clunk


def keypad_no():
    t = t_of(.42)
    return np.sign(np.sin(2 * np.pi * 220 * t)) * .5 * ((t < .16) | ((t > .22) & (t < .38))) * env(t.size, .003, .03)


def key_turn():
    a = clank(1900, .12) * .4
    b = place(.45, clank(900, .25) * .8, .16)
    c = place(.45, hp(rng.uniform(-1, 1, int(.12 * SR)), 3) * np.exp(-t_of(.12) * 40) * .3, .02)
    return mix(a, b, c)


def cabinet_creak():
    t = t_of(1.1)
    f = 180 + 70 * np.sin(2 * np.pi * .9 * t) + 40 * t
    ph = np.cumsum(f / SR)
    saw = (ph % 1.0) * 2 - 1
    grain = (rng.uniform(0, 1, t.size) < .02) * rng.uniform(-1, 1, t.size)
    x = (lp(saw, 18) * .5 + grain * .4) * env(t.size, .08, .25) * (0.5 + .5 * np.sin(np.pi * t / 1.1))
    return x + place(1.1, clank(600, .3) * .3, .95)


def pill_rattle():
    out = np.zeros(int(.6 * SR))
    for i in range(14):
        at = rng.uniform(0, .45)
        out += place(.6, ping(rng.uniform(2600, 4200), .05, 80) * rng.uniform(.3, .8), at)
    return out


# ── aquarium ───────────────────────────────────────────────────────────────
def murky_glug():
    t = t_of(1.6)
    out = np.zeros(t.size)
    for i in range(7):
        at = .05 + i * .19 + rng.uniform(-.03, .03)
        n = int(.22 * SR)
        tt = t_of(.22)
        f = 120 + 260 * tt / .22 + rng.uniform(-20, 20)
        bub = np.sin(2 * np.pi * np.cumsum(f / SR)) * np.exp(-tt * 14)
        out += place(1.6, bub * rng.uniform(.5, 1.), at)
    low = lp(rng.uniform(-1, 1, t.size), 60) * env(t.size, .3, .6) * 2.5
    return out + low


def flicker_hum():
    t = t_of(1.4)
    hum = (np.sin(2 * np.pi * 60 * t) + .5 * np.sin(2 * np.pi * 120 * t)) * .4
    gate = np.repeat(rng.uniform(0, 1, 70) > .35, t.size // 70 + 1)[:t.size]
    return hum * gate * env(t.size, .01, .3) + hp(rng.uniform(-1, 1, t.size), 3) * gate * .05


# ── garage ─────────────────────────────────────────────────────────────────
def garage_door():
    """Chain-drive opener: motor whine, rattling rollers, a thunk at the top."""
    dur = 3.2
    t = t_of(dur)
    motor = np.sin(2 * np.pi * np.cumsum((96 + 6 * np.sin(2 * np.pi * 3 * t)) / SR)) * .5
    motor += np.sin(2 * np.pi * 192 * t) * .2
    rattle = np.zeros(t.size)
    for at in np.arange(.1, 2.8, .085):
        rattle += place(dur, clank(rng.uniform(300, 520), .08) * rng.uniform(.15, .35), at + rng.uniform(-.01, .01))
    body = (motor + rattle) * env(t.size, .25, .35)
    thunk = place(dur, lp(clank(70, .4), 4) * 1.2, 2.85)
    return body + thunk


def tool_clank(i):
    return clank([420, 610, 880][i], .55)


def screw_rattle():
    out = np.zeros(int(.7 * SR))
    for k in range(26):
        out += place(.7, clank(rng.uniform(2400, 4800), .07) * rng.uniform(.15, .5), rng.uniform(0, .55))
    return out


def jar_clink():
    return mix(ping(2200, .4, 12, ((1, 1.), (2.7, .5), (5.1, .25))), place(.4, ping(2900, .25, 20) * .4, .03))


def trash_bag():
    t = t_of(.9)
    crinkle = hp(rng.uniform(-1, 1, t.size), 2) * (rng.uniform(0, 1, t.size) < .25)
    crinkle = lp(crinkle, 3) * env(t.size, .02, .3)
    thud = lp(rng.uniform(-1, 1, t.size), 90) * np.exp(-t * 7) * 6
    return crinkle * 1.2 + place(.9, thud, .3)


def bin_drop():
    t = t_of(.6)
    thud = lp(rng.uniform(-1, 1, t.size), 120) * np.exp(-t * 9) * 8
    return mix(thud, clank(150, .5) * .3)


def tape_rip():
    t = t_of(.55)
    f = 1 - t / .55
    x = hp(rng.uniform(-1, 1, t.size), 2) * (0.6 + .4 * np.sin(2 * np.pi * 80 * t)) * env(t.size, .01, .08)
    return x * (.4 + .6 * f)


def marker_squeak():
    t = t_of(.5)
    f = 2600 + 500 * np.sin(2 * np.pi * 7 * t)
    return np.sin(2 * np.pi * np.cumsum(f / SR)) * .25 * env(t.size, .02, .1) + hp(rng.uniform(-1, 1, t.size), 2) * .08


def idea_ding():
    """A lightbulb moment: a rising bell arpeggio."""
    out = np.zeros(int(1.3 * SR))
    for k, f in enumerate([1046, 1318, 1568, 2093]):
        out += place(1.3, ping(f, 1.0, 5), k * .07) * (.9 - k * .12)
    return out


def broom_sweep():
    t = t_of(.6)
    shh = lp(hp(rng.uniform(-1, 1, t.size), 2), 4)
    return shh * np.sin(np.pi * t / .6) ** 2


# ── the shadow ─────────────────────────────────────────────────────────────
def shadow_sting():
    """A low dissonant swell with a thin glassy whine on top, cut off sharp. ~2.4 s."""
    dur = 2.4
    t = t_of(dur)
    swell = np.clip(t / 1.9, 0, 1) ** 2.2 * (t < 2.15)
    low = sum(np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) for f in (55.0, 58.3, 82.4, 87.3)) * .3
    whine = np.sin(2 * np.pi * (1760 + 40 * np.sin(2 * np.pi * .7 * t)) * t) * .08 + np.sin(2 * np.pi * 1866 * t) * .05
    air = lp(hp(rng.uniform(-1, 1, t.size), 2), 3) * .12
    return (low + whine + air) * swell


def light_pop():
    t = t_of(.7)
    pop = hp(rng.uniform(-1, 1, t.size), 2) * np.exp(-t * 60) * 1.2
    hum_die = (np.sin(2 * np.pi * 120 * t) * .4) * np.exp(-t * 9)
    tink = place(.7, ping(3400, .3, 18) * .25, .04)
    return pop + hum_die + tink


def breath():
    """A slow exhale close by, mostly noise."""
    t = t_of(1.6)
    shape = np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** 1.5
    x = lp(rng.uniform(-1, 1, t.size), 5) - lp(rng.uniform(-1, 1, t.size), 40)
    return x * shape


def garage_tone():
    """Room tone: a fridge-like hum, a slow dripping tap and wind against the big door. Loops."""
    dur = 24.0
    t = t_of(dur)
    hum = (np.sin(2 * np.pi * 59.5 * t) * .25 + np.sin(2 * np.pi * 119 * t) * .1) * (0.8 + .2 * np.sin(2 * np.pi * t / dur))
    wind = lp(rng.uniform(-1, 1, t.size), 140) * 6 * (0.5 + .5 * np.sin(2 * np.pi * t / 8) ** 2)
    drips = np.zeros(t.size)
    for at in np.arange(1.3, dur - .5, 3.7):
        drips += place(dur, ping(1400 + rng.uniform(-80, 80), .3, 25) * .25, at)
    x = hum + wind * .5 + drips
    fade = int(.5 * SR)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    path = write("air_garage", x, .5)
    ogg = OUT / "air_garage.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-c:a", "libvorbis", "-q:a", "3", str(ogg)], check=True)
    path.unlink()
    print("wrote air_garage.ogg")


if __name__ == "__main__":
    write("phone_ring", phone_ring(), .7)
    write("phone_answer", phone_answer(), .6)
    write("phone_end", phone_end(), .6)
    write("text_chime", text_chime(), .6)
    write("keypad_beep", keypad_beep(), .5)
    write("keypad_ok", keypad_ok(), .7)
    write("keypad_no", keypad_no(), .45)
    write("key_turn", key_turn(), .7)
    write("cabinet_creak", cabinet_creak(), .6)
    write("pill_rattle", pill_rattle(), .5)
    write("murky_glug", murky_glug(), .7)
    write("flicker_hum", flicker_hum(), .45)
    write("garage_door", garage_door(), .75)
    for i in range(3):
        write(f"tool_clank_{i}", tool_clank(i), .6)
    write("screw_rattle", screw_rattle(), .55)
    write("trash_bag", trash_bag(), .7)
    write("bin_drop", bin_drop(), .7)
    write("tape_rip", tape_rip(), .55)
    write("marker_squeak", marker_squeak(), .5)
    write("idea_ding", idea_ding(), .6)
    write("broom_sweep", broom_sweep(), .5)
    write("shadow_sting", shadow_sting(), .7)
    write("light_pop", light_pop(), .7)
    write("breath", breath(), .5)
    garage_tone()
