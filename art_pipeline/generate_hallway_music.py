#!/usr/bin/env python3
"""
Lighthearted, Fun, Cozy Non-Halloween Hallway Hub Music Composer for Sort Anything!
Uses FluidSynth + FluidR3_GM.sf2 + FFmpeg to render a cheerful 32-bar (~65s) C-major
cozy boutique / whimsical hub theme with Marimba, Acoustic Nylon Guitar, Electric Piano,
Playful Flute, Upright Bass, and Soft Shakers/Brushes -> assets/audio/bgm_hallway_cozy.ogg.
"""

import os
import struct
import subprocess

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(BASE_DIR, "assets", "audio")
os.makedirs(AUDIO_DIR, exist_ok=True)

SF2_PATH = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
PPQ = 480
BPM = 118  # Breezy, cheerful, lighthearted cozy-hub groove!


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

    def note(self, start_beat, dur_beats, pitch, vel=88):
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
    octave = int(name[-1])
    key = name[:-1]
    return (octave + 1) * 12 + NOTE_OFFSETS[key]


def compose_hallway_midi(midi_path):
    total_bars = 32
    total_beats = total_bars * 4

    marimba = MidiTrack(channel=0, program=12)   # Warm cheerful Marimba lead
    guitar = MidiTrack(channel=1, program=24)    # Acoustic Nylon Guitar bossa/cozy strums
    epiano = MidiTrack(channel=2, program=4)     # Rhodes Electric Piano warm chords
    bass = MidiTrack(channel=3, program=32)      # Acoustic Upright Bass cozy bounce
    flute = MidiTrack(channel=4, program=73)     # Breezy playful Flute countermelody
    drums = MidiTrack(channel=9, program=None)   # Soft shakers, rimshot & brush kick

    for tr, vol, pan in [
        (marimba, 108, 60), (guitar, 88, 38), (epiano, 78, 86),
        (bass, 100, 64), (flute, 82, 74), (drums, 74, 64)
    ]:
        tr.cc(0, 7, vol)
        tr.cc(0, 10, pan)

    # Sunny, happy Cmaj7 -> Am7 -> Dm7 -> G7 cozy lounge / plaza progression!
    chords_A = [
        (["C4", "E4", "G4", "B4"], "C3", "G2"),
        (["A3", "C4", "E4", "G4"], "A2", "E2"),
        (["D4", "F4", "A4", "C5"], "D3", "A2"),
        (["G3", "B3", "D4", "F4"], "G2", "D3"),
        (["E4", "G4", "B4", "D5"], "E3", "B2"),
        (["A3", "C4", "E4", "G4"], "A2", "E2"),
        (["D4", "F4", "A4", "C5"], "D3", "A2"),
        (["G3", "B3", "D4", "F4"], "G2", "D3"),
    ]
    chords_B = [
        (["F3", "A3", "C4", "E4"], "F2", "C3"),
        (["G3", "B3", "D4", "F4"], "G2", "D3"),
        (["E3", "G3", "B3", "D4"], "E2", "B2"),
        (["A3", "C4", "E4", "G4"], "A2", "E2"),
        (["D4", "F4", "A4", "C5"], "D3", "A2"),
        (["F3", "A3", "C4", "E4"], "F2", "C3"),
        (["C4", "E4", "G4", "B4"], "C3", "G2"),
        (["G3", "B3", "D4", "F4"], "G2", "D3"),
    ]
    prog = chords_A + chords_A + chords_B + chords_A

    # Joyful lighthearted Marimba melody A (8 bars)
    mel_A = [
        (0.0, 0.45, "E5"), (0.5, 0.45, "G5"), (1.0, 0.75, "C6"), (2.0, 0.45, "B5"), (2.5, 0.45, "G5"), (3.0, 0.7, "E5"),
        (4.0, 0.45, "C5"), (4.5, 0.45, "E5"), (5.0, 0.75, "A5"), (6.0, 0.45, "G5"), (6.5, 0.45, "E5"), (7.0, 0.7, "C5"),
        (8.0, 0.45, "D5"), (8.5, 0.45, "F5"), (9.0, 0.75, "A5"), (10.0, 0.45, "G5"), (10.5, 0.45, "F5"), (11.0, 0.7, "D5"),
        (12.0, 0.45, "B4"), (12.5, 0.45, "D5"), (13.0, 0.75, "G5"), (14.0, 0.9, "F5"), (15.0, 0.7, "D5"),
        (16.0, 0.45, "E5"), (16.5, 0.45, "G5"), (17.0, 0.45, "B5"), (17.5, 0.45, "D6"), (18.0, 0.85, "C6"), (19.0, 0.7, "B5"),
        (20.0, 0.45, "A5"), (20.5, 0.45, "G5"), (21.0, 0.75, "E5"), (22.0, 0.9, "C5"), (23.0, 0.7, "E5"),
        (24.0, 0.45, "F5"), (24.5, 0.45, "A5"), (25.0, 0.75, "C6"), (26.0, 0.45, "B5"), (26.5, 0.45, "A5"), (27.0, 0.7, "F5"),
        (28.0, 0.45, "G5"), (28.5, 0.45, "A5"), (29.0, 0.45, "B5"), (29.5, 0.45, "D6"), (30.0, 1.4, "C6"),
    ]

    mel_B = [
        (0.0, 0.65, "A5"), (0.75, 0.25, "G5"), (1.0, 0.65, "F5"), (2.0, 0.45, "A5"), (2.5, 0.45, "C6"), (3.0, 0.75, "E6"),
        (4.0, 0.65, "D6"), (4.75, 0.25, "C6"), (5.0, 0.65, "B5"), (6.0, 0.85, "G5"), (7.0, 0.7, "B5"),
        (8.0, 0.65, "C6"), (8.75, 0.25, "B5"), (9.0, 0.65, "G5"), (10.0, 0.85, "E5"), (11.0, 0.7, "G5"),
        (12.0, 0.45, "A5"), (12.5, 0.45, "B5"), (13.0, 0.75, "C6"), (14.0, 0.9, "E5"), (15.0, 0.7, "G5"),
        (16.0, 0.45, "F5"), (16.5, 0.45, "G5"), (17.0, 0.75, "A5"), (18.0, 0.45, "C6"), (18.5, 0.45, "B5"), (19.0, 0.75, "A5"),
        (20.0, 0.45, "A5"), (20.5, 0.45, "C6"), (21.0, 0.75, "E6"), (22.0, 0.85, "D6"), (23.0, 0.7, "C6"),
        (24.0, 0.45, "E5"), (24.5, 0.45, "G5"), (25.0, 0.75, "C6"), (26.0, 0.85, "G5"), (27.0, 0.7, "E5"),
        (28.0, 0.45, "D5"), (28.5, 0.45, "F5"), (29.0, 0.45, "A5"), (29.5, 0.45, "B5"), (30.0, 1.4, "G5"),
    ]

    for bar_off, mel, use_flute in [
        (0, mel_A, False),
        (8, mel_A, True),
        (16, mel_B, True),
        (24, mel_A, True),
    ]:
        b0 = bar_off * 4.0
        for st, dur, pn in mel:
            p = N(pn)
            marimba.note(b0 + st, dur, p, 96)
            if use_flute and st % 1.0 == 0.0:
                flute.note(b0 + st, dur * 1.35, p, 72)

    for bar in range(total_bars):
        b = bar * 4.0
        chord_notes, root_n, fifth_n = prog[bar]
        cn = [N(x) for x in chord_notes]

        # Cozy bouncy bossa bass!
        bass.note(b + 0.0, 1.3, N(root_n), 92)
        bass.note(b + 1.5, 0.45, N(fifth_n), 78)
        bass.note(b + 2.0, 1.3, N(fifth_n), 88)
        bass.note(b + 3.5, 0.45, N(root_n), 76)

        # Warm Electric Piano gentle pad
        for idx, p in enumerate(cn):
            epiano.note(b + 0.0 + idx * 0.03, 3.6, p, 58)

        # Breezy Acoustic Guitar syncopated pluck pattern
        for beat in (0.0, 1.5, 2.5, 3.0):
            for idx, p in enumerate(cn):
                guitar.note(b + beat + idx * 0.015, 0.42, p, 68)

        # Light cozy percussion (36=Soft Kick, 37=Rimshot, 70=Maracas/Shaker)
        drums.note(b + 0.0, 0.2, 36, 72)
        drums.note(b + 1.5, 0.15, 36, 56)
        drums.note(b + 2.0, 0.2, 36, 68)
        drums.note(b + 1.0, 0.15, 37, 62)
        drums.note(b + 2.5, 0.15, 37, 58)
        drums.note(b + 3.5, 0.15, 37, 62)
        for sub in range(8):
            drums.note(b + sub * 0.5, 0.1, 70, 50 if (sub % 2 == 0) else 36)

    write_midi(midi_path, [marimba, guitar, epiano, bass, flute, drums], bpm=BPM, total_beats=total_beats)


def main():
    midi_path = os.path.join(AUDIO_DIR, "_hallway_cozy.mid")
    raw_wav = os.path.join(AUDIO_DIR, "_hallway_cozy_raw.wav")
    out_ogg = os.path.join(AUDIO_DIR, "bgm_hallway_cozy.ogg")

    compose_hallway_midi(midi_path)
    subprocess.run(
        ["fluidsynth", "-ni", "-g", "0.75", "-r", "44100", "-F", raw_wav, SF2_PATH, midi_path],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
    )
    exact_dur = 128.0 * 60.0 / float(BPM)
    subprocess.run(
        [
            "ffmpeg", "-y", "-i", raw_wav, "-t", f"{exact_dur:.4f}",
            "-af", f"afade=t=in:st=0:d=0.05,afade=t=out:st={exact_dur - 0.12:.4f}:d=0.12",
            "-c:a", "libvorbis", "-q:a", "5", out_ogg
        ],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
    )
    os.remove(midi_path)
    os.remove(raw_wav)
    print(f"Rendered lighthearted Hallway BGM ({exact_dur:.1f}s) to {out_ogg}!")


if __name__ == "__main__":
    main()
