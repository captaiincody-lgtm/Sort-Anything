"""Arcade Prize Vault: a chiptune loop and arcade sound effects, all synthesized.
Run: python3 art_pipeline/generate_arcade_audio.py   (numpy; ffmpeg for the .ogg)"""
from pathlib import Path
import subprocess, wave
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(1980)


def write(name, x, peak=0.9):
    x = x / max(1e-6, np.max(np.abs(x))) * peak
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    return path


def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def hz(n):
    return 440 * 2 ** ((n - 69) / 12)


def pulse(f, dur, duty=.25, amp=1., env=(0.004, 0.08, .6, .06)):
    t = t_of(dur)
    ph = np.cumsum(np.full(t.size, f) / SR) if np.isscalar(f) else np.cumsum(f / SR)
    x = np.where((ph % 1.0) < duty, 1.0, -1.0)
    return amp * x * adsr(t.size, *env)


def tri(f, dur, amp=1., env=(0.003, 0.05, .8, .05)):
    t = t_of(dur)
    ph = np.cumsum(np.full(t.size, f) / SR) if np.isscalar(f) else np.cumsum(f / SR)
    x = 4 * np.abs((ph % 1.0) - .5) - 1
    return amp * x * adsr(t.size, *env)


def noise(dur, amp=1., decay=30.):
    t = t_of(dur)
    return amp * rng.uniform(-1, 1, t.size) * np.exp(-t * decay)


def adsr(n, a, d, s, r):
    env = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n); env[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na); env[na:na + nd] = np.linspace(1, s, nd)
    nr = min(nr, n); env[n - nr:] *= np.linspace(1, 0, nr)
    return env


def lowpass(x, a=.2):
    y = np.zeros_like(x); acc = 0.
    aa = np.broadcast_to(np.asarray(a, dtype=float), x.shape)
    for i, v in enumerate(x):
        acc += aa[i] * (v - acc); y[i] = acc
    return y


def mix_at(out, x, t0):
    i = int(t0 * SR)
    j = min(out.size, i + x.size)
    out[i:j] += x[:j - i]


def music():
    """C major arcade pop, 128 bpm, 32 bars, seamless loop."""
    bpm, bars = 128, 32
    beat = 60 / bpm
    total = bars * 4 * beat
    out = np.zeros(int(total * SR) + SR * 2)
    C, G, Am, F, Dm, E = 48, 43, 45, 41, 50, 52
    prog = [C, G, Am, F, C, G, F, G, Am, F, C, G, Dm, G, C, C] * 2
    minor = {Am, Dm}
    # lead melody, 8 eighth notes a bar, 0 = rest
    A = [72, 0, 76, 79, 81, 79, 76, 74], [74, 0, 71, 74, 79, 0, 77, 76], [76, 0, 72, 76, 81, 84, 83, 81], [77, 0, 81, 0, 79, 77, 76, 74]
    B = [72, 76, 79, 84, 83, 79, 76, 79], [74, 79, 83, 86, 84, 83, 79, 77], [77, 81, 84, 81, 79, 77, 76, 74], [79, 0, 79, 81, 83, 0, 84, 0]
    Cc = [81, 0, 81, 84, 83, 81, 79, 76], [77, 0, 77, 81, 79, 77, 76, 72], [76, 79, 84, 79, 76, 72, 74, 76], [74, 76, 77, 79, 81, 83, 84, 0]
    D = [86, 84, 81, 84, 86, 0, 89, 88], [86, 83, 79, 83, 86, 0, 84, 83], [84, 81, 77, 81, 84, 0, 88, 86], [84, 0, 0, 0, 72, 74, 76, 79]
    melody = list(A) + list(B) + list(Cc) + list(D)
    melody = melody + melody
    eighth = beat / 2
    for b in range(bars):
        t0 = b * 4 * beat
        root = prog[b]
        third = 3 if root in minor else 4
        # triangle bass: root-octave bounce
        for k in range(8):
            n = root - 12 + (12 if k % 2 else 0)
            mix_at(out, tri(hz(n), eighth * .9, .55), t0 + k * eighth)
        # arpeggio pulse (12.5% duty), sixteenths
        arp = [root + 12, root + 12 + third, root + 19, root + 24]
        for k in range(16):
            mix_at(out, pulse(hz(arp[k % 4]), beat / 4 * .8, .125, .12, (0.002, .03, .5, .02)), t0 + k * beat / 4)
        # lead
        for k, n in enumerate(melody[b]):
            if n:
                vib = hz(n) * (1 + .006 * np.sin(2 * np.pi * 6 * t_of(eighth * .95)))
                mix_at(out, pulse(vib, eighth * .95, .5 if b % 8 < 4 else .25, .32), t0 + k * eighth)
        # drums: kick on 1 & 3, snare on 2 & 4, hats on eighths
        for k in range(4):
            if k % 2 == 0:
                tk = t_of(.18)
                kick = np.sin(2 * np.pi * np.cumsum(120 * np.exp(-tk * 30) + 45) / SR) * np.exp(-tk * 14)
                mix_at(out, kick * .9, t0 + k * beat)
            else:
                mix_at(out, lowpass(noise(.18, .5, 18), .5), t0 + k * beat)
        for k in range(8):
            mix_at(out, np.diff(noise(.05, .18, 70), prepend=0), t0 + k * eighth)
    loop = out[:int(total * SR)]
    tail = out[int(total * SR):]
    loop[:tail.size] += tail[:loop.size]
    wav = write("bgm_prize_vault", loop, .8)
    ogg = OUT / "bgm_prize_vault.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
    wav.unlink()


def arp(notes, step, duty=.25, amp=1., env=(0.002, .04, .6, .04), wave_fn=None):
    out = np.zeros(int((len(notes) * step + .3) * SR))
    for i, n in enumerate(notes):
        x = (wave_fn or pulse)(hz(n), step * 1.3, duty, amp, env) if wave_fn is None else wave_fn(hz(n), step * 1.3)
        mix_at(out, x, i * step)
    return out


def sfx():
    # vacuum: rising filtered noise
    t = t_of(.38)
    v = lowpass(rng.uniform(-1, 1, t.size), .08 + .25 * t / .38) * np.sin(np.pi * t / .38) ** .6
    write("prize_vac", v, .5)
    # pops into the sack
    for i, f in enumerate([880, 1046, 1318]):
        tt = t_of(.08)
        write("prize_pop_%d" % i, np.sin(2 * np.pi * np.cumsum(f * (1 + 2 * np.exp(-tt * 60))) / SR) * np.exp(-tt * 40), .5)
    # dumping the sack into the hopper: whoosh + clatter
    d = np.zeros(int(1.0 * SR))
    mix_at(d, lowpass(noise(.8, 1., 3), .15), 0)
    for k in range(26):
        tt = t_of(.05)
        mix_at(d, np.sin(2 * np.pi * rng.uniform(900, 2600) * tt) * np.exp(-tt * 80) * .5, .1 + k * .028 + rng.uniform(0, .02))
    write("sack_dump", d, .7)
    # toss whoosh
    t = t_of(.3)
    write("toss_whoosh", lowpass(rng.uniform(-1, 1, t.size), .1 + .3 * np.sin(np.pi * t / .3)) * np.sin(np.pi * t / .3), .55)
    # hoop scores: bright 3-note arcade dings
    for i, base in enumerate([72, 74, 76]):
        write("hoop_score_%d" % i, arp([base, base + 4, base + 7, base + 12], .045, .5, 1., (0.001, .03, .5, .05)), .55)
    # wrong hoop buzzer
    t = t_of(.45)
    bz = np.where(((np.cumsum(np.full(t.size, 92.0)) / SR) % 1) < .5, 1., -1.) * adsr(t.size, .005, .05, .8, .08)
    bz += .5 * np.where(((np.cumsum(np.full(t.size, 97.0)) / SR) % 1) < .5, 1., -1.) * adsr(t.size, .005, .05, .8, .08)
    write("hoop_wrong", lowpass(bz, .3), .6)
    # miss thunk
    t = t_of(.25)
    write("hoop_miss", np.sin(2 * np.pi * np.cumsum(160 * np.exp(-t * 12) + 60) / SR) * np.exp(-t * 18) + lowpass(noise(.25, .4, 25), .2), .6)
    # combo up and fever
    write("combo_up", arp([72, 76, 79, 84, 88], .05, .25), .5)
    f = np.zeros(int(1.6 * SR))
    for k, n in enumerate([60, 64, 67, 72, 76, 79, 84, 88, 91, 96]):
        mix_at(f, pulse(hz(n), .22, .5, .5, (0.002, .05, .7, .1)), k * .06)
    mix_at(f, pulse(hz(84), .8, .25, .4) + pulse(hz(88), .8, .25, .3) + pulse(hz(91), .8, .25, .3), .62)
    write("fever_start", f, .65)
    # shuffle alarm
    s = np.zeros(int(1.6 * SR))
    for k in range(6):
        mix_at(s, pulse(hz(84 if k % 2 == 0 else 79), .18, .5, .6, (0.002, .01, .9, .02)), k * .24)
    write("shuffle_alarm", s, .55)
    # UFO warble
    t = t_of(1.4)
    fr = 660 + 220 * np.sin(2 * np.pi * 5 * t) + 300 * t
    write("ufo_warble", np.sin(2 * np.pi * np.cumsum(fr) / SR) * adsr(t.size, .1, .1, .8, .3), .4)
    # bonus coin cascade
    write("bonus_hit", arp([88, 91, 96, 91, 96, 100, 103], .04, .5, 1., (0.001, .02, .5, .06)), .55)
    # ticket spit
    tk = np.zeros(int(.6 * SR))
    for k in range(18):
        tt = t_of(.012)
        mix_at(tk, rng.uniform(-1, 1, tt.size) * np.exp(-tt * 300), k * .03)
    write("ticket_spit", tk, .5)
    # claw sounds
    t = t_of(1.2)
    write("claw_drop", pulse(220 * (1 - .4 * t / 1.2), 1.2, .5, .5, (0.01, .1, .7, .2)) * .6 + lowpass(noise(1.2, .2, 1), .05), .45)
    t = t_of(.3)
    write("claw_grab", np.sin(2 * np.pi * 140 * t) * np.exp(-t * 20) + lowpass(noise(.3, .6, 30), .4), .6)
    ch = np.zeros(int(.9 * SR))
    mix_at(ch, np.sin(2 * np.pi * np.cumsum(120 * np.exp(-t_of(.3) * 10) + 50) / SR) * np.exp(-t_of(.3) * 12), 0)
    mix_at(ch, arp([84, 88, 91], .06, .5, .6), .2)
    write("prize_chute", ch, .6)
    j = np.zeros(int(2.2 * SR))
    for k, n in enumerate([72, 72, 72, 76, 79, 76, 79, 84]):
        mix_at(j, pulse(hz(n), .2 if k < 7 else .9, .5, .5, (0.002, .04, .7, .1)), [0, .14, .28, .42, .62, .82, .96, 1.12][k])
        mix_at(j, tri(hz(n - 12), .2 if k < 7 else .9, .4), [0, .14, .28, .42, .62, .82, .96, 1.12][k])
    write("jackpot", j, .65)
    # TIX-E chirps
    r = np.zeros(int(.5 * SR))
    for k in range(4):
        f0 = rng.uniform(700, 1400)
        tt = t_of(.08)
        mix_at(r, pulse(f0 * (1 + .5 * tt / .08), .08, .5, .5, (0.002, .01, .8, .02)), k * .1)
    write("tixe_beep", r, .45)
    # shelf full + secret code
    write("shelf_full", arp([76, 79, 84, 83, 84, 88], .07, .25, 1., (0.002, .04, .7, .08)), .55)
    write("konami_1up", arp([76, 79, 88, 84, 86, 91], .08, .5, 1., (0.002, .03, .8, .05)), .55)


if __name__ == "__main__":
    sfx()
    music()
    print("arcade audio done")
