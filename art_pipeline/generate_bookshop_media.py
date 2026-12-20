#!/usr/bin/env python3
"""Generates Door 6 (Moon & Moth Cozy Fantasy Bookshop) 2D art & cozy fantasy audio:
  - assets/textures/merchants/barnaby_quill.png (painted barn owl shopkeeper portrait)
  - assets/textures/ui/icon_bookmark.png (gilded ribbon bookmark currency icon)
  - assets/audio/book_thwack_0..2.wav (crisp wooden shelf-slotting thwacks)
  - assets/audio/page_flutter_0..1.wav (magical flapping page flutter)
  - assets/audio/owl_hoot.wav (soft warm barn owl hoot)
  - assets/audio/cart_roll.wav (wooden library trolley wheel roll)
  - assets/audio/bookshop_theme.wav (cozy harp + celesta + warm pad fantasy bookshop loop)
"""
import math
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
MERCH_DIR = ROOT / "assets" / "textures" / "merchants"
UI_DIR = ROOT / "assets" / "textures" / "ui"
AUDIO_DIR = ROOT / "assets" / "audio"
MERCH_DIR.mkdir(parents=True, exist_ok=True)
UI_DIR.mkdir(parents=True, exist_ok=True)
AUDIO_DIR.mkdir(parents=True, exist_ok=True)


def generate_barnaby_quill_portrait() -> None:
    """Cozy stylized 512x512 portrait of Barnaby Quill, the spectacled barn-owl librarian."""
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Soft feathered body & emerald knit scarf
    d.ellipse([96, 255, 416, 510], fill=(226, 206, 178, 255), outline=(66, 44, 38, 255), width=6)
    # Wing shoulders (warm tawny owl plumage)
    d.pieslice([76, 265, 220, 515], 110, 290, fill=(166, 118, 78, 255), outline=(66, 44, 38, 255), width=5)
    d.pieslice([292, 265, 436, 515], 250, 70, fill=(166, 118, 78, 255), outline=(66, 44, 38, 255), width=5)
    # Breast feather speckles
    for row in range(4):
        for col in range(5):
            cx = 175 + col * 40 + (row % 2) * 16
            cy = 372 + row * 30
            d.arc([cx - 10, cy - 6, cx + 10, cy + 8], 10, 170, fill=(154, 114, 82, 255), width=3)

    # Cozy emerald & gold-striped bookshop scarf
    d.rounded_rectangle([138, 304, 374, 362], radius=24, fill=(32, 118, 86, 255), outline=(22, 56, 46, 255), width=5)
    for sx in range(165, 355, 36):
        d.rectangle([sx, 308, sx + 10, 358], fill=(244, 202, 102, 255))
    # Hanging scarf tail
    d.rounded_rectangle([290, 342, 348, 452], radius=14, fill=(28, 104, 76, 255), outline=(22, 56, 46, 255), width=5)
    d.rectangle([294, 412, 344, 424], fill=(244, 202, 102, 255))

    # Owl head & feathery ear tufts
    d.ellipse([116, 84, 396, 336], fill=(176, 126, 84, 255), outline=(66, 44, 38, 255), width=6)
    d.polygon([(130, 146), (96, 62), (186, 106)], fill=(154, 104, 68, 255), outline=(66, 44, 38, 255))
    d.polygon([(382, 146), (416, 62), (326, 106)], fill=(154, 104, 68, 255), outline=(66, 44, 38, 255))

    # Iconic heart-shaped cream barn-owl facial disc
    d.ellipse([134, 134, 276, 286], fill=(252, 242, 224, 255))
    d.ellipse([236, 134, 378, 286], fill=(252, 242, 224, 255))
    d.polygon([(156, 246), (256, 318), (356, 246)], fill=(252, 242, 224, 255))
    # Warm chestnut rim around facial disc
    d.arc([132, 132, 278, 288], 125, 295, fill=(122, 76, 48, 255), width=6)
    d.arc([234, 132, 380, 288], 245, 55, fill=(122, 76, 48, 255), width=6)

    # Big warm dark eyes with golden catchlights
    for ex in (202, 310):
        d.ellipse([ex - 26, 184, ex + 26, 236], fill=(32, 22, 34, 255))
        d.ellipse([ex - 12, 192, ex + 2, 206], fill=(255, 248, 230, 255))
        d.ellipse([ex + 6, 214, ex + 14, 222], fill=(246, 206, 118, 255))

    # Round antique brass librarian spectacles
    for ex in (202, 310):
        d.ellipse([ex - 42, 168, ex + 42, 252], outline=(238, 194, 88, 255), width=7)
        d.arc([ex - 34, 176, ex + 34, 244], 200, 255, fill=(255, 255, 255, 160), width=4)
    d.line([(244, 208), (268, 208)], fill=(238, 194, 88, 255), width=6)

    # Cute curved golden beak
    d.polygon([(242, 230), (270, 230), (256, 266)], fill=(240, 178, 72, 255), outline=(88, 56, 32, 255))

    # Tiny scholar beret perched jauntily on head + quill feather!
    d.ellipse([162, 54, 346, 120], fill=(74, 34, 92, 255), outline=(36, 18, 48, 255), width=5)
    d.line([(316, 78), (376, 26)], fill=(252, 236, 190, 255), width=7)
    d.polygon([(332, 64), (382, 20), (358, 72)], fill=(248, 212, 118, 255))

    img.save(MERCH_DIR / "barnaby_quill.png")


def generate_bookmark_icon() -> None:
    """64x64 gilded emerald & gold silk ribbon bookmark icon."""
    W, H = 64, 64
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [(16, 6), (48, 6), (48, 58), (32, 44), (16, 58)]
    d.polygon(pts, fill=(44, 178, 122, 255), outline=(255, 212, 104, 255))
    d.line(pts + [pts[0]], fill=(255, 212, 104, 255), width=3)
    # Golden star & tassel
    d.ellipse([26, 16, 38, 28], fill=(255, 224, 120, 255))
    d.ellipse([29, 19, 35, 25], fill=(255, 250, 230, 255))
    img.save(UI_DIR / "icon_bookmark.png")


def write_wav(path: Path, samples, sr: int = 44100) -> None:
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        buf = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(max(-0.98, min(0.98, s)) * 32767.0)))
            buf.extend(struct.pack("<h", v))
        wf.writeframes(bytes(buf))


def generate_bookshop_audio() -> None:
    sr = 44100
    rng = random.Random(20261220)

    # 1. Crisp wooden shelf-slotting book thwacks (book_thwack_0..2.wav)
    for idx, f_wood in enumerate([165.0, 192.0, 148.0]):
        n = int(sr * 0.14)
        samps = []
        lp = 0.0
        for i in range(n):
            t = i / sr
            body = math.sin(2.0 * math.pi * f_wood * math.exp(-t * 9.0) * t) * math.exp(-t * 36.0)
            tap = math.sin(2.0 * math.pi * (f_wood * 3.1) * t) * math.exp(-t * 62.0) * 0.45
            wn = rng.uniform(-1.0, 1.0)
            lp += (wn - lp) * 0.25
            slide = lp * math.exp(-t * 48.0) * 0.35
            samps.append((body * 0.72 + tap + slide) * 0.85)
        write_wav(AUDIO_DIR / f"book_thwack_{idx}.wav", samps, sr)

    # 2. Magical flapping page flutter (page_flutter_0..1.wav)
    for idx, rate in enumerate([15.0, 19.0]):
        n = int(sr * 0.36)
        samps = []
        lp1 = 0.0
        lp2 = 0.0
        for i in range(n):
            t = i / sr
            wn = rng.uniform(-1.0, 1.0)
            lp1 += (wn - lp1) * 0.35
            lp2 += (lp1 - lp2) * 0.08
            band = lp1 - lp2
            flap = (0.5 + 0.5 * math.sin(2.0 * math.pi * rate * t)) ** 1.6
            env = math.sin(math.pi * min(1.0, t / 0.36))
            shimmer = math.sin(2.0 * math.pi * (920.0 + idx * 140.0) * t) * math.exp(-t * 9.0) * 0.12
            samps.append((band * flap * 0.72 + shimmer) * env)
        write_wav(AUDIO_DIR / f"page_flutter_{idx}.wav", samps, sr)

    # 3. Soft warm barn owl hoot (owl_hoot.wav)
    n = int(sr * 0.55)
    samps = []
    phase = 0.0
    for i in range(n):
        t = i / sr
        if t < 0.14:
            u = t / 0.14
            freq = 440.0 + 45.0 * math.sin(u * math.pi)
            env = math.sin(u * math.pi) * 0.55
        elif t < 0.20:
            freq = 440.0
            env = 0.0
        else:
            u = min(1.0, (t - 0.20) / 0.35)
            freq = 465.0 - 65.0 * (u ** 1.4) + 8.0 * math.sin(t * 28.0)
            env = math.sin(u * math.pi) * 0.72
        phase += 2.0 * math.pi * freq / sr
        samps.append((math.sin(phase) * 0.8 + math.sin(phase * 2.0) * 0.15) * env * 0.65)
    write_wav(AUDIO_DIR / "owl_hoot.wav", samps, sr)

    # 4. Cozy wooden library book cart roll (cart_roll.wav)
    n = int(sr * 0.42)
    samps = []
    lp = 0.0
    for i in range(n):
        t = i / sr
        wn = rng.uniform(-1.0, 1.0)
        lp += (wn - lp) * 0.11
        rumble = lp * (0.65 + 0.35 * math.sin(2.0 * math.pi * 11.0 * t))
        squeak = math.sin(2.0 * math.pi * (1280.0 + 90.0 * math.sin(t * 14.0)) * t) * 0.04
        env = math.sin(math.pi * min(1.0, t / 0.42))
        samps.append((rumble * 0.68 + squeak) * env)
    write_wav(AUDIO_DIR / "cart_roll.wav", samps, sr)

    # 5. Cozy Fantasy Bookshop Ambient Music Loop (bookshop_theme.wav — 16s seamless waltz harp + celesta)
    dur = 16.0
    n = int(sr * dur)
    samps = [0.0] * n
    # Gentle D-minor / F-major cozy waltz arpeggio (120 BPM -> 0.5s per beat, 32 beats = 16s)
    chords = [
        [293.66, 349.23, 440.00, 523.25], # Dm7
        [233.08, 293.66, 349.23, 440.00], # Bbmaj7
        [261.63, 329.63, 392.00, 523.25], # C
        [220.00, 261.63, 329.63, 392.00], # Am7
        [293.66, 349.23, 440.00, 587.33], # Dm
        [196.00, 293.66, 349.23, 466.16], # Gm7
        [261.63, 329.63, 440.00, 523.25], # C6
        [220.00, 277.18, 329.63, 440.00], # A7 -> Dm
    ]
    for ci, ch in enumerate(chords):
        bar_t0 = ci * 2.0
        # Warm soft cello/pad sustain across bar
        s0 = int(bar_t0 * sr)
        s1 = min(n, int((bar_t0 + 2.0) * sr))
        root_f = ch[0] * 0.5
        for i in range(s0, s1):
            lt = (i - s0) / sr
            env = math.sin(math.pi * (lt / 2.0)) ** 0.7
            samps[i] += (math.sin(2.0 * math.pi * root_f * lt) * 0.085 + math.sin(2.0 * math.pi * root_f * 1.5 * lt) * 0.04) * env
        # Plucked harp & celesta notes across 4 sub-beats per bar
        for bi in range(4):
            nt0 = bar_t0 + bi * 0.5
            freq = ch[bi % len(ch)] * (2.0 if bi == 3 and ci % 2 == 1 else 1.0)
            ns0 = int(nt0 * sr)
            ns1 = min(n, int((nt0 + 1.15) * sr))
            for i in range(ns0, ns1):
                lt = (i - ns0) / sr
                env = math.exp(-lt * 4.2) * min(1.0, lt / 0.012)
                harp = math.sin(2.0 * math.pi * freq * lt) * 0.14 + math.sin(2.0 * math.pi * freq * 2.0 * lt) * 0.04 * math.exp(-lt * 8.0)
                samps[i] += harp * env
    write_wav(AUDIO_DIR / "bookshop_theme.wav", samps, sr)


if __name__ == "__main__":
    generate_barnaby_quill_portrait()
    generate_bookmark_icon()
    generate_bookshop_audio()
    print("Generated Barnaby Quill portrait, Bookmark icon, Bookshop SFX & 16s fantasy music loop!")
