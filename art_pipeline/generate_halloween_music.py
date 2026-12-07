#!/usr/bin/env python3
"""
Upbeat Halloween Multi-Track Music & New Foley Generator for Sort Anything!
Composes a 32-bar (~58 second), lively, bouncy, fun Halloween track in D harmonic minor
using General MIDI + FluidSynth (FluidR3_GM.sf2) with:
  - Xylophone & Marimba lead melody
  - Baroque Harpsichord rhythmic chops
  - Tiptoeing Pizzicato Strings
  - Driving Upright Walking Bass
  - Spooky-Cozy Pipe Organ & Celesta sparkles
  - Skeleton Woodblocks, Shakers & Swing Drums (Ch 10)
Also synthesizes new tactile SFX: jar_clink, lid_pop, trinket_chime, chain_jingle,
kid_thankyou, crt_static, frank_buzz, and rat_squeak.
"""

import os
import math
import wave
import struct
import random
import subprocess

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(BASE_DIR, "assets", "audio")
os.makedirs(AUDIO_DIR, exist_ok=True)

SF2_PATH = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
PPQ = 480
BPM = 132  # Upbeat, bouncy, fun Halloween swing tempo!


# ---------------- Minimal Pure-Python Standard MIDI File (SMF Type 1) Writer ----------------

def vlq(val):
    buf = [val & 0x7F]
    val >>= 7
    while val:
        buf.append((val & 0x7F) | 0x80)
        val >>= 7
    return bytes(reversed(buf))


class MidiTrack:
    def __init__(self, channel=0, program=None):
        self.channel = channel
        self.events = []
        if program is not None:
            self.events.append((0, 0, bytes([0xC0 | channel, program])))

    def cc(self, tick, controller, value):
        self.events.append((tick, 1, bytes([0xB0 | self.channel, controller, value])))

    def note(self, start_beat, dur_beats, pitch, vel=90):
        t0 = int(round(start_beat * PPQ))
        t1 = int(round((start_beat + max(0.05, dur_beats)) * PPQ))
        self.events.append((t0, 2, bytes([0x90 | self.channel, pitch, max(1, min(127, vel))])))
        self.events.append((t1, 0, bytes([0x80 | self.channel, pitch, 0])))

    def build(self, total_beats):
        self.events.sort(key=lambda e: (e[0], e[1]))
        out = bytearray()
        last_t = 0
        for t, _, data in self.events:
            delta = max(0, t - last_t)
            out.extend(vlq(delta))
            out.extend(data)
            last_t = t
        end_t = int(round(total_beats * PPQ))
        out.extend(vlq(max(0, end_t - last_t)))
        out.extend(b"\xFF\x2F\x00")
        return b"MTrk" + struct.pack(">I", len(out)) + bytes(out)


def write_midi(filepath, tracks, bpm=BPM, total_beats=128):
    # Tempo meta track
    tempo_us = int(round(60_000_000 / bpm))
    meta = bytearray()
    meta.extend(vlq(0))
    meta.extend(b"\xFF\x51\x03" + tempo_us.to_bytes(3, "big"))
    meta.extend(vlq(0))
    meta.extend(b"\xFF\x58\x04\x04\x02\x18\x08")
    meta.extend(vlq(int(round(total_beats * PPQ))))
    meta.extend(b"\xFF\x2F\x00")
    tempo_chunk = b"MTrk" + struct.pack(">I", len(meta)) + bytes(meta)

    header = b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks) + 1, PPQ)
    with open(filepath, "wb") as f:
        f.write(header)
        f.write(tempo_chunk)
        for tr in tracks:
            f.write(tr.build(total_beats))


NOTE_OFFSETS = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def N(name):
    if name[-1].isdigit():
        octave = int(name[-1])
        key = name[:-1]
        return (octave + 1) * 12 + NOTE_OFFSETS[key]
    raise ValueError(name)


def compose_upbeat_halloween_midi(midi_path):
    """Composes a super catchy, upbeat, bouncy 32-bar Halloween candy-sorting theme in D harmonic minor!"""
    total_bars = 32
    total_beats = total_bars * 4

    xylo = MidiTrack(channel=0, program=13)      # Xylophone (bouncy skeleton-dance lead!)
    harpsi = MidiTrack(channel=1, program=6)     # Harpsichord (crisp gothic offbeat bounce!)
    pizz = MidiTrack(channel=2, program=45)      # Pizzicato Strings (playful tiptoe!)
    bass = MidiTrack(channel=3, program=32)      # Acoustic Upright Bass (driving oom-pah swing!)
    organ = MidiTrack(channel=4, program=19)     # Church Organ (warm spooky chords!)
    celesta = MidiTrack(channel=5, program=8)    # Celesta (magical candy-shop sparkle!)
    drums = MidiTrack(channel=9, program=None)   # General MIDI Percussion!

    # Balanced stereo panning & volumes
    for tr, vol, pan in [
        (xylo, 112, 64), (harpsi, 86, 40), (pizz, 92, 88),
        (bass, 108, 64), (organ, 68, 52), (celesta, 90, 78), (drums, 92, 64)
    ]:
        tr.cc(0, 7, vol)
        tr.cc(0, 10, pan)

    # Chord progression (32 bars = A(8) + A'(8) + B(8) + C/Turnaround(8))
    # Dm - Dm - Gm - A7 | Bb - A7 - Dm - A7 (Classic fun Halloween bounce!)
    chords_A = [
        ("Dm", ["D3", "F3", "A3"], "D2", "A2"),
        ("Dm", ["D3", "F3", "A3"], "D2", "F2"),
        ("Gm", ["G3", "Bb3", "D4"], "G2", "D3"),
        ("A7", ["A3", "C#4", "E4", "G4"], "A2", "E2"),
        ("Bb", ["Bb3", "D4", "F4"], "Bb2", "F2"),
        ("A7", ["A3", "C#4", "E4"], "A2", "C#3"),
        ("Dm", ["D3", "F3", "A3"], "D2", "A2"),
        ("A7", ["A3", "C#4", "E4", "G4"], "A2", "G2"),
    ]
    # B-section: playful candy-shop lift into F major -> C7 -> Gm -> A7!
    chords_B = [
        ("F", ["F3", "A3", "C4"], "F2", "C3"),
        ("C7", ["E3", "G3", "Bb3", "C4"], "C3", "G2"),
        ("Dm", ["D3", "F3", "A3"], "D2", "A2"),
        ("Bb", ["Bb3", "D4", "F4"], "Bb2", "F2"),
        ("Gm", ["G3", "Bb3", "D4"], "G2", "D3"),
        ("Dm", ["D3", "F3", "A3"], "D2", "F2"),
        ("E7", ["E3", "G#3", "B3", "D4"], "E2", "B2"),
        ("A7", ["A3", "C#4", "E4", "G4"], "A2", "E2"),
    ]
    progression = chords_A + chords_A + chords_B + chords_A

    # Catchy 8-bar Halloween Xylophone Lead Motif A (bouncy dotted & staccato!)
    melody_A = [
        # Bar 0 (Dm)
        (0.0, 0.4, "D5"), (0.5, 0.4, "F5"), (1.0, 0.4, "A5"), (1.5, 0.4, "F5"),
        (2.0, 0.45, "D5"), (2.5, 0.4, "E5"), (3.0, 0.45, "F5"), (3.5, 0.35, "D5"),
        # Bar 1 (Dm)
        (4.0, 0.4, "A5"), (4.5, 0.4, "Bb5"), (5.0, 0.4, "A5"), (5.5, 0.4, "G5"),
        (6.0, 0.65, "F5"), (7.0, 0.4, "E5"), (7.5, 0.4, "D5"),
        # Bar 2 (Gm)
        (8.0, 0.4, "G5"), (8.5, 0.4, "Bb5"), (9.0, 0.4, "D6"), (9.5, 0.4, "Bb5"),
        (10.0, 0.45, "G5"), (10.5, 0.4, "A5"), (11.0, 0.45, "Bb5"), (11.5, 0.4, "G5"),
        # Bar 3 (A7)
        (12.0, 0.45, "A5"), (12.5, 0.4, "G5"), (13.0, 0.45, "F5"), (13.5, 0.4, "E5"),
        (14.0, 0.85, "C#5"), (15.0, 0.4, "E5"), (15.5, 0.4, "A5"),
        # Bar 4 (Bb)
        (16.0, 0.45, "Bb5"), (16.5, 0.4, "A5"), (17.0, 0.45, "G5"), (17.5, 0.4, "F5"),
        (18.0, 0.5, "D5"), (19.0, 0.4, "F5"), (19.5, 0.4, "Bb5"),
        # Bar 5 (A7)
        (20.0, 0.45, "A5"), (20.5, 0.4, "G5"), (21.0, 0.45, "E5"), (21.5, 0.4, "C#5"),
        (22.0, 0.6, "A4"), (23.0, 0.4, "C#5"), (23.5, 0.4, "E5"),
        # Bar 6 (Dm)
        (24.0, 0.45, "D5"), (24.5, 0.4, "F5"), (25.0, 0.45, "A5"), (25.5, 0.4, "D6"),
        (26.0, 0.45, "C#6"), (26.5, 0.4, "D6"), (27.0, 0.7, "A5"),
        # Bar 7 (A7 turnaround)
        (28.0, 0.4, "G5"), (28.5, 0.4, "F5"), (29.0, 0.4, "E5"), (29.5, 0.4, "C#5"),
        (30.0, 0.5, "A5"), (31.0, 0.4, "E5"), (31.5, 0.4, "C#5"),
    ]

    # Playful B-section Melody (joyful candy-shop wonder!)
    melody_B = [
        # Bar 0 (F)
        (0.0, 0.5, "C6"), (0.75, 0.25, "A5"), (1.0, 0.45, "F5"), (1.5, 0.4, "A5"),
        (2.0, 0.45, "C6"), (2.5, 0.4, "D6"), (3.0, 0.7, "C6"),
        # Bar 1 (C7)
        (4.0, 0.45, "Bb5"), (4.5, 0.4, "A5"), (5.0, 0.45, "G5"), (5.5, 0.4, "E5"),
        (6.0, 0.75, "C5"), (7.0, 0.4, "G5"), (7.5, 0.4, "Bb5"),
        # Bar 2 (Dm)
        (8.0, 0.45, "A5"), (8.5, 0.4, "G5"), (9.0, 0.45, "F5"), (9.5, 0.4, "D5"),
        (10.0, 0.45, "F5"), (10.5, 0.4, "A5"), (11.0, 0.7, "D6"),
        # Bar 3 (Bb)
        (12.0, 0.45, "D6"), (12.5, 0.4, "C6"), (13.0, 0.45, "Bb5"), (13.5, 0.4, "A5"),
        (14.0, 0.8, "F5"), (15.0, 0.4, "Bb5"), (15.5, 0.4, "D6"),
        # Bar 4 (Gm)
        (16.0, 0.45, "G5"), (16.5, 0.4, "A5"), (17.0, 0.45, "Bb5"), (17.5, 0.4, "C6"),
        (18.0, 0.45, "D6"), (18.5, 0.4, "Bb5"), (19.0, 0.7, "G5"),
        # Bar 5 (Dm)
        (20.0, 0.45, "F5"), (20.5, 0.4, "G5"), (21.0, 0.45, "A5"), (21.5, 0.4, "Bb5"),
        (22.0, 0.45, "A5"), (22.5, 0.4, "F5"), (23.0, 0.7, "D5"),
        # Bar 6 (E7)
        (24.0, 0.45, "E5"), (24.5, 0.4, "G#5"), (25.0, 0.45, "B5"), (25.5, 0.4, "D6"),
        (26.0, 0.45, "C6"), (26.5, 0.4, "B5"), (27.0, 0.7, "G#5"),
        # Bar 7 (A7)
        (28.0, 0.35, "A5"), (28.5, 0.35, "C#6"), (29.0, 0.35, "E6"), (29.5, 0.35, "C#6"),
        (30.0, 0.45, "A5"), (30.5, 0.4, "G5"), (31.0, 0.4, "F5"), (31.5, 0.4, "E5"),
    ]

    # Place melodies across all 32 bars (with celesta doubling octaves on sections 2 & 4!)
    for sec_idx, (bar_off, mel, use_celesta) in enumerate([
        (0, melody_A, False),
        (8, melody_A, True),
        (16, melody_B, True),
        (24, melody_A, True),
    ]):
        b0 = bar_off * 4.0
        for st, dur, pitch_name in mel:
            p = N(pitch_name)
            vel = 104 if (st % 1.0 == 0.0) else 88
            xylo.note(b0 + st, dur, p, vel)
            if use_celesta:
                celesta.note(b0 + st, dur * 1.15, p, 74)

    # Rhythm section for all 32 bars!
    for bar in range(total_bars):
        b = bar * 4.0
        _, chord_notes, root_n, fifth_n = progression[bar]
        cn = [N(x) for x in chord_notes]

        # Driving bouncy Upright Bass (oom-pah + walking pickup!)
        bass.note(b + 0.0, 0.75, N(root_n), 104)
        bass.note(b + 1.0, 0.45, N(root_n) + 12, 76)
        bass.note(b + 2.0, 0.75, N(fifth_n), 98)
        bass.note(b + 3.0, 0.45, N(fifth_n) + 7, 80)
        if bar % 4 == 3:
            bass.note(b + 3.5, 0.4, N(fifth_n) + 2, 82)

        # Crisp Baroque Harpsichord on offbeats (& of 1, 2, 3, 4)
        for beat in (0.5, 1.5, 2.5, 3.5):
            for idx, p in enumerate(cn):
                harpsi.note(b + beat + idx * 0.02, 0.28, p + 12, 74)

        # Bouncy Pizzicato Strings on beats 2 & 4 + playful arpeggio
        for p in cn:
            pizz.note(b + 1.0, 0.35, p + 12, 84)
            pizz.note(b + 3.0, 0.35, p + 12, 88)

        # Warm Spooky Pipe Organ pad every 2 bars (adds gothic richness without mud!)
        if bar % 2 == 0:
            for p in cn:
                organ.note(b + 0.0, 3.6, p, 58)

        # Upbeat Halloween Swing Percussion (GM Channel 10: 36=Kick, 38=Snare, 42=HiHat, 76=HiWoodblock, 77=LoWoodblock, 70=Maracas)
        drums.note(b + 0.0, 0.2, 36, 92)   # Kick on 1
        drums.note(b + 2.0, 0.2, 36, 86)   # Kick on 3
        drums.note(b + 1.0, 0.2, 38, 74)   # Crisp snare on 2
        drums.note(b + 3.0, 0.2, 38, 82)   # Crisp snare on 4
        # Skeleton woodblock clatter!
        drums.note(b + 0.5, 0.15, 76, 68)
        drums.note(b + 1.5, 0.15, 77, 64)
        drums.note(b + 2.5, 0.15, 76, 72)
        drums.note(b + 3.5, 0.15, 77, 68)
        if bar % 4 == 3:
            drums.note(b + 3.25, 0.12, 76, 78)
            drums.note(b + 3.50, 0.12, 77, 80)
            drums.note(b + 3.75, 0.12, 76, 86)
        # Shakers on every 8th note for bouncy energy!
        for sub in range(8):
            drums.note(b + sub * 0.5, 0.1, 70, 56 if (sub % 2 == 0) else 42)

    write_midi(midi_path, [xylo, harpsi, pizz, bass, organ, celesta, drums], bpm=BPM, total_beats=total_beats)


def render_halloween_bgm():
    midi_path = os.path.join(AUDIO_DIR, "_halloween_upbeat.mid")
    raw_wav = os.path.join(AUDIO_DIR, "_halloween_upbeat_raw.wav")
    out_ogg = os.path.join(AUDIO_DIR, "bgm_halloween_upbeat.ogg")

    compose_upbeat_halloween_midi(midi_path)

    # Render through FluidSynth + studio FluidR3 GM SoundFont!
    cmd = [
        "fluidsynth", "-ni", "-g", "0.75", "-r", "44100",
        "-F", raw_wav, SF2_PATH, midi_path
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    # Trim to exact 32-bar loop duration (128 beats @ 132 BPM = 58.1818s) & encode to crisp stereo OGG!
    exact_dur = 128.0 * 60.0 / float(BPM)
    ff_cmd = [
        "ffmpeg", "-y", "-i", raw_wav,
        "-t", f"{exact_dur:.4f}",
        "-af", "afade=t=in:st=0:d=0.05,afade=t=out:st={:.4f}:d=0.12".format(exact_dur - 0.12),
        "-c:a", "libvorbis", "-q:a", "5", out_ogg
    ]
    subprocess.run(ff_cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    os.remove(midi_path)
    os.remove(raw_wav)
    print(f"Rendered studio upbeat Halloween BGM ({exact_dur:.1f}s) to {out_ogg}!")


# ---------------- Additional Tactile Foley SFX ----------------

SR = 22050


def save_wav(filename, samples):
    path = os.path.join(AUDIO_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(v * 32767.0)))
        wf.writeframes(bytes(frames))


def make_new_sfx():
    rng = random.Random(77)

    # 1. Glass candy jar clink (crisp musical glass ping when candy drops inside!)
    n = int(SR * 0.24)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.002) * math.exp(-t * 18.0)
        sig = (
            0.55 * math.sin(2 * math.pi * 1046.5 * t)
            + 0.30 * math.sin(2 * math.pi * 2349.3 * t) * math.exp(-t * 25.0)
            + 0.18 * math.sin(2 * math.pi * 3520.0 * t) * math.exp(-t * 42.0)
        )
        out.append(sig * env * 0.85)
    save_wav("jar_clink.wav", out)

    # 2. Cork/brass lid pop-seal!
    n = int(SR * 0.28)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 22.0)
        freq = 180.0 + 460.0 * (1.0 - math.exp(-t * 40.0))
        phase += 2 * math.pi * freq / SR
        pop = math.sin(phase) * env * 0.75
        ring = math.sin(2 * math.pi * 1568.0 * t) * math.exp(-t * 16.0) * 0.28
        out.append(pop + ring)
    save_wav("lid_pop.wav", out)

    # 3. Delicate metal chain jingle (for swinging trinkets in the Binder!)
    n = int(SR * 0.34)
    out = [0.0] * n
    for k, (off, freq) in enumerate([(0.0, 2960.0), (0.04, 3520.0), (0.09, 4186.0), (0.14, 3135.0)]):
        st = int(off * SR)
        for j in range(int(0.16 * SR)):
            p = st + j
            if p < n:
                t = j / SR
                out[p] += math.sin(2 * math.pi * freq * t) * math.exp(-t * 26.0) * 0.26
    save_wav("chain_jingle.wav", out)

    # 4. Magical trinket collected chime!
    n = int(SR * 0.95)
    out = [0.0] * n
    for idx, freq in enumerate([659.25, 880.0, 1174.66, 1567.98, 2093.0]):
        st = int(idx * 0.075 * SR)
        for j in range(int(0.5 * SR)):
            p = st + j
            if p < n:
                t = j / SR
                env = min(1.0, t / 0.004) * math.exp(-t * 7.0)
                out[p] += (0.65 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(4 * math.pi * freq * t)) * env * 0.3
    save_wav("trinket_chime.wav", out)

    # 5. Cute happy kid cheer / "Thank you!" melodic chime
    n = int(SR * 0.55)
    out = [0.0] * n
    for idx, freq in enumerate([587.33, 739.99, 880.0, 1174.66]):
        st = int(idx * 0.08 * SR)
        for j in range(int(0.24 * SR)):
            p = st + j
            if p < n:
                t = j / SR
                env = math.sin(min(1.0, t / 0.24) * math.pi)
                out[p] += (0.6 * math.sin(2 * math.pi * freq * t) + 0.3 * math.sin(2 * math.pi * freq * 2.0 * t)) * env * 0.28
    save_wav("kid_thankyou.wav", out)

    # 6. Loopable retro CRT TV static hiss (SILENT by default in game unless volume turned up!)
    n = int(SR * 1.8)
    out = []
    prev = 0.0
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        # Soft pink-ish CRT static + subtle 60Hz hum
        filt = 0.55 * w + 0.45 * prev
        prev = filt
        hum = 0.08 * math.sin(2 * math.pi * 60.0 * (i / SR))
        out.append((filt * 0.38 + hum))
    save_wav("crt_static.wav", out)

    # 7. Goofy animatronic Frankenstein motor whir + spooky groan!
    n = int(SR * 0.9)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(min(1.0, t / 0.9) * math.pi)
        freq = 115.0 - 25.0 * (t / 0.9) + 6.0 * math.sin(2 * math.pi * 9.0 * t)
        phase += 2 * math.pi * freq / SR
        groan = math.tanh(math.sin(phase) * 2.0 + math.sin(phase * 2.0) * 0.8) * 0.42
        whir = math.sin(2 * math.pi * 340.0 * t) * (0.5 + 0.5 * math.sin(2 * math.pi * 16.0 * t)) * 0.14
        out.append((groan + whir) * env)
    save_wav("frank_buzz.wav", out)

    # 8. Mischievous tiny rat squeak!
    n = int(SR * 0.22)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        u = t / 0.22
        env = math.sin(u * math.pi) ** 0.7
        freq = 2100.0 + 950.0 * math.sin(u * math.pi)
        phase += 2 * math.pi * freq / SR
        out.append(math.sin(phase) * env * 0.42)
    save_wav("rat_squeak.wav", out)

    print("Generated all 8 new gothic/jar/trinket/CRT/Frankenstein/rat SFX WAVs!")


def main():
    render_halloween_bgm()
    make_new_sfx()


if __name__ == "__main__":
    main()
