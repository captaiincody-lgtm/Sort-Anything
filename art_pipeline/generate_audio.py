#!/usr/bin/env python3
"""
Procedural Cozy Audio & Foley Generator for Sort Anything!
Synthesizes crisp, tactile ASMR sorting SFX (wrapper crinkle, pop, marimba stack plink,
bag pour, radar shimmer, set-complete fanfare, playful dog bark, mischievous cat meow,
door creak/knock, coin chime, and a gentle cozy looping Halloween music-box theme).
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


def make_pickup_pop():
    """Crisp bubbly candy pickup pop + subtle wrapper crinkle."""
    dur = 0.14
    n = int(SR * dur)
    rng = random.Random(11)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 28.0)
        freq = 360.0 + 520.0 * (1.0 - math.exp(-t * 35.0))
        phase += 2.0 * math.pi * freq / SR
        tone = math.sin(phase) * 0.55 + math.sin(phase * 2.0) * 0.18
        # Short wrapper crinkle transient at start
        crinkle = (rng.uniform(-1.0, 1.0) * math.exp(-t * 65.0)) * 0.25
        out.append((tone * env + crinkle) * 0.85)
    save_wav("candy_pickup.wav", out)


def make_stack_plink():
    """Warm wooden marimba/kalimba plink — pitch-shifted dynamically in Godot for combos!"""
    dur = 0.28
    n = int(SR * dur)
    out = []
    f0 = 523.25  # C5 base
    for i in range(n):
        t = i / SR
        attack = min(1.0, t / 0.004)
        env = attack * math.exp(-t * 14.0)
        sig = (
            0.65 * math.sin(2 * math.pi * f0 * t)
            + 0.22 * math.sin(2 * math.pi * f0 * 2.0 * t) * math.exp(-t * 22.0)
            + 0.12 * math.sin(2 * math.pi * f0 * 3.98 * t) * math.exp(-t * 35.0)
        )
        # Soft tactile click at contact
        thock = math.sin(2 * math.pi * 160.0 * t) * math.exp(-t * 90.0) * 0.35
        out.append((sig * env + thock) * 0.9)
    save_wav("candy_stack.wav", out)


def make_bag_pour():
    """Rustling bag + cascading waterfall of rattling candies!"""
    dur = 0.72
    n = int(SR * dur)
    rng = random.Random(23)
    out = [0.0] * n
    # Rustle noise envelope
    prev = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(min(1.0, t / dur) * math.pi)
        noise = rng.uniform(-1.0, 1.0)
        hp = noise - prev * 0.65
        prev = noise
        out[i] += hp * env * 0.22
    # Add 26 mini candy clinks cascading
    for k in range(26):
        start = int((0.04 + k * 0.022 + rng.uniform(-0.008, 0.008)) * SR)
        freq = rng.uniform(680.0, 1450.0)
        clink_len = int(0.055 * SR)
        for j in range(clink_len):
            idx = start + j
            if 0 <= idx < n:
                jt = j / SR
                out[idx] += math.sin(2 * math.pi * freq * jt) * math.exp(-jt * 65.0) * 0.22
    save_wav("bag_pour.wav", out)


def make_set_complete():
    """Joyful sparkling major-9th celebration arpeggio!"""
    notes = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51]
    dur = 1.35
    n = int(SR * dur)
    out = [0.0] * n
    for idx, freq in enumerate(notes):
        start = int(idx * 0.085 * SR)
        for j in range(int(0.65 * SR)):
            p = start + j
            if p >= n:
                break
            t = j / SR
            env = min(1.0, t / 0.005) * math.exp(-t * 5.2)
            tone = (
                0.6 * math.sin(2 * math.pi * freq * t)
                + 0.25 * math.sin(2 * math.pi * freq * 2.0 * t) * math.exp(-t * 10.0)
                + 0.15 * math.sin(2 * math.pi * freq * 3.0 * t) * math.exp(-t * 16.0)
            )
            out[p] += tone * env * 0.32
    save_wav("set_complete.wav", out)


def make_radar_ping():
    """Magical shimmering candy radar chime."""
    dur = 0.85
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.02) * math.exp(-t * 3.5)
        vib = 1.0 + 0.015 * math.sin(2 * math.pi * 12.0 * t)
        sig = (
            0.5 * math.sin(2 * math.pi * 880.0 * vib * t)
            + 0.35 * math.sin(2 * math.pi * 1318.5 * vib * t)
            + 0.2 * math.sin(2 * math.pi * 1760.0 * t) * math.exp(-t * 6.0)
        )
        out.append(sig * env * 0.7)
    save_wav("radar_ping.wav", out)


def make_dog_bark():
    """Playful bouncy double-woof for Barnaby the Zoomies Pup!"""
    dur = 0.55
    n = int(SR * dur)
    rng = random.Random(33)
    out = [0.0] * n
    for offset in (0.02, 0.25):
        start = int(offset * SR)
        blen = int(0.18 * SR)
        phase = 0.0
        for j in range(blen):
            p = start + j
            if p >= n:
                break
            t = j / SR
            env = math.sin((j / blen) * math.pi) ** 0.7
            # Pitch rises then falls playfully
            freq = 210.0 + 190.0 * math.sin((j / blen) * math.pi)
            phase += 2 * math.pi * freq / SR
            bark = (
                0.55 * math.sin(phase)
                + 0.35 * math.sin(phase * 2.0)
                + 0.2 * math.sin(phase * 3.0)
                + rng.uniform(-0.18, 0.18)
            )
            out[p] += math.tanh(bark * 1.4) * env * 0.65
    save_wav("dog_bark.wav", out)


def make_cat_meow():
    """Playful mischievous 'mrrrow!' for Mochi the Chaos Cat!"""
    dur = 0.52
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = t / dur
        env = math.sin(u * math.pi) ** 0.65
        # Classic rising-then-falling cat meow pitch curve + trill
        freq = 540.0 + 360.0 * math.sin(u * math.pi * 0.9) - 180.0 * u
        trill = 1.0 + 0.04 * math.sin(2 * math.pi * 28.0 * t) * (1.0 - u)
        phase += 2 * math.pi * freq * trill / SR
        sig = (
            0.55 * math.sin(phase)
            + 0.32 * math.sin(phase * 2.0)
            + 0.18 * math.sin(phase * 3.0)
            + 0.08 * math.sin(phase * 4.0)
        )
        out.append(sig * env * 0.6)
    save_wav("cat_meow.wav", out)


def make_pet_happy():
    """Sweet heart chime when petting Barnaby or Mochi!"""
    notes = [659.25, 880.0, 1174.66]
    dur = 0.55
    n = int(SR * dur)
    out = [0.0] * n
    for idx, freq in enumerate(notes):
        start = int(idx * 0.07 * SR)
        for j in range(int(0.35 * SR)):
            p = start + j
            if p >= n:
                break
            t = j / SR
            env = min(1.0, t / 0.005) * math.exp(-t * 9.0)
            out[p] += (math.sin(2 * math.pi * freq * t) + 0.3 * math.sin(4 * math.pi * freq * t)) * env * 0.35
    save_wav("pet_happy.wav", out)


def make_upgrade_buy():
    """Cash-register / candy-shop bell ding!"""
    dur = 0.48
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.003) * math.exp(-t * 6.5)
        sig = (
            0.55 * math.sin(2 * math.pi * 1046.5 * t)
            + 0.35 * math.sin(2 * math.pi * 1567.98 * t)
            + 0.25 * math.sin(2 * math.pi * 2093.0 * t)
        )
        out.append(sig * env * 0.7)
    save_wav("upgrade_buy.wav", out)


def make_door_open():
    """Warm cozy wooden latch click + inviting chime."""
    dur = 0.35
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        click = math.sin(2 * math.pi * 220.0 * t) * math.exp(-t * 55.0) * 0.6
        chime = math.sin(2 * math.pi * 440.0 * t) * math.exp(-max(0.0, t - 0.06) * 10.0) * (1.0 if t > 0.06 else 0.0) * 0.4
        out.append(click + chime)
    save_wav("door_open.wav", out)


def make_door_knock():
    """Double wooden knock for teaser Coming Soon doors."""
    dur = 0.38
    n = int(SR * dur)
    out = [0.0] * n
    for offset in (0.02, 0.17):
        start = int(offset * SR)
        for j in range(int(0.09 * SR)):
            p = start + j
            if p < n:
                t = j / SR
                env = math.exp(-t * 48.0)
                out[p] += (math.sin(2 * math.pi * 175.0 * t) * 0.7 + math.sin(2 * math.pi * 310.0 * t) * 0.3) * env * 0.85
    save_wav("door_knock.wav", out)


def make_cozy_bgm():
    """Gentle, playful, spooky-cute Halloween candy-shop music box + marimba loop (~16 seconds)."""
    # Whimsical waltz/lullaby in A minor / C major playful Halloween-candy vibe!
    bpm = 112.0
    step = 60.0 / bpm / 2.0  # 8th note
    melody = [
        # Bar 1-2 (Spooky-cute bouncy motif)
        ("A4", 0), ("C5", 1), ("E5", 2), ("A5", 3), ("G5", 4), ("E5", 5), ("D5", 6), ("C5", 7),
        ("F4", 8), ("A4", 9), ("C5", 10), ("F5", 11), ("E5", 12), ("C5", 13), ("B4", 14), ("G#4", 15),
        # Bar 3-4 (Warm candy shop wonder)
        ("A4", 16), ("C5", 17), ("E5", 18), ("G5", 19), ("F5", 20), ("E5", 21), ("D5", 22), ("B4", 23),
        ("C5", 24), ("E5", 25), ("G5", 26), ("C6", 27), ("B5", 28), ("G5", 29), ("E5", 30), ("C5", 31),
        # Bar 5-6 (Playful tiptoe)
        ("D5", 32), ("F5", 33), ("A5", 34), ("G5", 35), ("F5", 36), ("D5", 37), ("E5", 38), ("C5", 39),
        ("B4", 40), ("D5", 41), ("F5", 42), ("E5", 43), ("D5", 44), ("B4", 45), ("G#4", 46), ("B4", 47),
        # Bar 7-8 (Cozy resolution)
        ("A4", 48), ("E5", 49), ("C5", 50), ("A5", 51), ("G5", 52), ("E5", 53), ("C5", 54), ("B4", 55),
        ("A4", 56), ("C5", 58), ("E5", 60), ("A4", 62),
    ]
    bass = [
        ("A2", 0), ("E3", 2), ("A2", 4), ("E3", 6),
        ("F2", 8), ("C3", 10), ("E2", 12), ("B2", 14),
        ("A2", 16), ("E3", 18), ("G2", 20), ("D3", 22),
        ("C3", 24), ("G3", 26), ("C3", 28), ("G3", 30),
        ("D3", 32), ("A3", 34), ("C3", 36), ("G3", 38),
        ("B2", 40), ("F3", 42), ("E2", 44), ("B2", 46),
        ("A2", 48), ("E3", 50), ("G2", 52), ("E3", 54),
        ("A2", 56), ("E3", 60),
    ]
    note_map = {
        "E2": 82.41, "F2": 87.31, "G2": 98.00, "A2": 110.00, "B2": 123.47,
        "C3": 130.81, "D3": 146.83, "E3": 164.81, "F3": 174.61, "G3": 196.00, "A3": 220.00,
        "F4": 349.23, "G#4": 415.30, "A4": 440.00, "B4": 493.88,
        "C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.00, "B5": 987.77, "C6": 1046.50,
    }

    total_steps = 64
    total_dur = total_steps * step
    n = int(SR * total_dur)
    out = [0.0] * n

    for note_name, st in melody:
        freq = note_map[note_name]
        start = int(st * step * SR)
        note_len = int(0.45 * SR)
        for j in range(note_len):
            p = (start + j) % n
            t = j / SR
            env = min(1.0, t / 0.006) * math.exp(-t * 6.5)
            tone = 0.65 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 2.0 * t) * math.exp(-t * 12.0)
            out[p] += tone * env * 0.22

    for note_name, st in bass:
        freq = note_map[note_name]
        start = int(st * step * SR)
        note_len = int(0.55 * SR)
        for j in range(note_len):
            p = (start + j) % n
            t = j / SR
            env = min(1.0, t / 0.012) * math.exp(-t * 4.2)
            tone = 0.8 * math.sin(2 * math.pi * freq * t) + 0.15 * math.sin(2 * math.pi * freq * 2.0 * t)
            out[p] += tone * env * 0.18

    save_wav("bgm_candy_shop.wav", out)


def main():
    make_pickup_pop()
    make_stack_plink()
    make_bag_pour()
    make_set_complete()
    make_radar_ping()
    make_dog_bark()
    make_cat_meow()
    make_pet_happy()
    make_upgrade_buy()
    make_door_open()
    make_door_knock()
    make_cozy_bgm()
    print("Generated all 12 procedural cozy audio WAV files!")


if __name__ == "__main__":
    main()
