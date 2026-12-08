#!/usr/bin/env python3
"""
Upgrades Bedroom Wall Posters to unmistakable 96x128 Heavy/Death Metal Band Posters
with crazy spiky jagged thorn-branch metal logos + generates cozy pink-accented
personal bedroom surfaces (bedroom_wall.png, pink_rug.png, pink_quilt.png) & phone audio!
"""

import os
import math
import wave
import struct
import random
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROP_TEX = os.path.join(BASE_DIR, "assets", "textures", "props")
POSTER_TEX = os.path.join(BASE_DIR, "assets", "textures", "posters")
AUDIO_DIR = os.path.join(BASE_DIR, "assets", "audio")
for d in (PROP_TEX, POSTER_TEX, AUDIO_DIR):
    os.makedirs(d, exist_ok=True)


def draw_spiky_metal_logo(draw, cx, top_y, width, height, color, outline_col, seed):
    """Draws an unmistakable, wild, symmetrical jagged thorn-branch Death Metal / Black Metal band logo!"""
    rng = random.Random(seed)
    # Symmetrical tangled spiky metal branches radiating from center!
    for side in (-1, 1):
        # Main jagged horizontal spine + tall upward/downward lightning-thorn spikes
        for i in range(9):
            frac = i / 8.0
            x0 = int(cx + side * frac * (width * 0.44))
            y0 = top_y + height // 2 + int(math.sin(frac * math.pi * 2.5) * 4)
            # Jagged tall upper thorn
            uh = int((height * 0.48) * (1.0 - frac * 0.35) * rng.uniform(0.65, 1.15))
            ux = x0 + side * rng.randint(-4, 7)
            uy = max(top_y + 2, y0 - uh)
            # Jagged lower drip/fang thorn
            dh = int((height * 0.45) * (1.0 - frac * 0.28) * rng.uniform(0.55, 1.15))
            dx = x0 + side * rng.randint(-5, 6)
            dy = min(top_y + height - 2, y0 + dh)

            # Outline first for razor-sharp contrast
            draw.polygon([(x0 - 2, y0), (ux, uy - 1), (x0 + 2, y0)], fill=outline_col)
            draw.polygon([(x0 - 2, y0), (dx, dy + 1), (x0 + 2, y0)], fill=outline_col)
            draw.polygon([(x0 - 1, y0), (ux, uy), (x0 + 1, y0)], fill=color)
            draw.polygon([(x0 - 1, y0), (dx, dy), (x0 + 1, y0)], fill=color)

            # Cross-slashes & barbed roots connecting adjacent spikes (classic death-metal logo chaos!)
            if i < 8:
                nx = int(cx + side * ((i + 1) / 8.0) * (width * 0.44))
                draw.line([(x0, y0), (nx, y0 + rng.randint(-5, 5))], fill=outline_col, width=4)
                draw.line([(x0, y0), (nx, y0 + rng.randint(-5, 5))], fill=color, width=2)
                draw.line([(x0, y0 - 4), (nx + side * 3, y0 + 5)], fill=color, width=1)

        # Sweeping wing-tips at the outer edges of the metal logo!
        ex = int(cx + side * width * 0.48)
        draw.line([(int(cx + side * width * 0.30), top_y + height // 2), (ex, top_y + 3)], fill=color, width=2)
        draw.line([(int(cx + side * width * 0.32), top_y + height // 2), (ex, top_y + height - 4)], fill=color, width=2)

    # Central inverted-cross / dagger spire
    draw.polygon([(cx - 4, top_y + height // 2), (cx, top_y + 1), (cx + 4, top_y + height // 2)], fill=color)
    draw.polygon([(cx - 3, top_y + height // 2), (cx, top_y + height - 1), (cx + 3, top_y + height // 2)], fill=color)


def make_death_metal_posters():
    """6 unmistakable 96x128 Death Metal / Thrash / Goth-Metal band posters with wild spiky logos!"""
    W, H = 96, 128

    # 1. CRYPTROT — Crimson & Bone Death Metal Skull-Throne Poster
    p1 = Image.new("RGBA", (W, H), (12, 8, 16, 255))
    d = ImageDraw.Draw(p1)
    d.rectangle([2, 2, W - 3, H - 3], outline=(225, 32, 62, 255), width=2)
    draw_spiky_metal_logo(d, W // 2, 6, 86, 36, (242, 236, 238, 255), (185, 22, 48, 255), 101)
    # Huge fierce horned metal skull with crossed guitars/axes!
    d.line([(16, 108), (80, 52)], fill=(195, 200, 215, 255), width=5)
    d.line([(80, 108), (16, 52)], fill=(195, 200, 215, 255), width=5)
    # Curved demon horns
    d.polygon([(30, 62), (12, 46), (26, 72)], fill=(215, 38, 62, 255))
    d.polygon([(66, 62), (84, 46), (70, 72)], fill=(215, 38, 62, 255))
    d.ellipse([26, 52, 70, 94], fill=(235, 228, 220, 255), outline=(18, 10, 20, 255), width=2)
    d.rectangle([36, 86, 60, 102], fill=(235, 228, 220, 255))
    for tx in range(39, 59, 4):
        d.line([(tx, 88), (tx, 102)], fill=(14, 8, 18, 255), width=1)
    d.polygon([(33, 68), (44, 73), (35, 79)], fill=(215, 24, 48, 255))
    d.polygon([(63, 68), (52, 73), (61, 79)], fill=(215, 24, 48, 255))
    d.polygon([(46, 78), (48, 84), (50, 78)], fill=(16, 10, 20, 255))
    # Tour date stripes at bottom
    d.rectangle([14, 110, 82, 115], fill=(225, 32, 62, 255))
    d.rectangle([22, 118, 74, 121], fill=(230, 225, 232, 255))
    p1.save(os.path.join(POSTER_TEX, "poster_crypt.png"))

    # 2. NEKROFANG — Black/Crimson Blood-Moon Black Metal Poster
    p2 = Image.new("RGBA", (W, H), (16, 6, 14, 255))
    d = ImageDraw.Draw(p2)
    d.rectangle([2, 2, W - 3, H - 3], outline=(255, 58, 122, 255), width=2)
    draw_spiky_metal_logo(d, W // 2, 6, 88, 38, (255, 62, 128, 255), (25, 6, 18, 255), 202)
    # Huge crimson blood moon + jagged cathedral silhouette + pentagram!
    d.ellipse([18, 46, 78, 106], fill=(195, 24, 52, 255))
    # Star-pentagram lines inside moon
    pts = []
    for k in range(5):
        a = -math.pi / 2 + k * (math.tau / 5.0)
        pts.append((int(48 + math.cos(a) * 28), int(76 + math.sin(a) * 28)))
    for k in range(5):
        d.line([pts[k], pts[(k + 2) % 5]], fill=(16, 6, 14, 255), width=2)
    d.polygon([(14, 112), (28, 76), (38, 92), (48, 62), (58, 92), (68, 76), (82, 112)], fill=(12, 6, 14, 255))
    d.rectangle([16, 115, 80, 120], fill=(245, 235, 242, 255))
    p2.save(os.path.join(POSTER_TEX, "poster_vampire.png"))

    # 3. ACID MOTH — Toxic Green Sludge/Doom Metal Poster
    p3 = Image.new("RGBA", (W, H), (10, 18, 14, 255))
    d = ImageDraw.Draw(p3)
    d.rectangle([2, 2, W - 3, H - 3], outline=(115, 255, 92, 255), width=2)
    draw_spiky_metal_logo(d, W // 2, 5, 88, 36, (125, 255, 102, 255), (16, 34, 18, 255), 303)
    # Giant death's-head moth with skull pattern on thorax!
    d.polygon([(48, 68), (8, 48), (14, 96), (48, 86)], fill=(48, 178, 78, 255), outline=(140, 255, 120, 255))
    d.polygon([(48, 68), (88, 48), (82, 96), (48, 86)], fill=(48, 178, 78, 255), outline=(140, 255, 120, 255))
    d.ellipse([20, 62, 34, 76], fill=(12, 18, 14, 255), outline=(255, 58, 72, 255), width=2)
    d.ellipse([62, 62, 76, 76], fill=(12, 18, 14, 255), outline=(255, 58, 72, 255), width=2)
    d.ellipse([39, 54, 57, 98], fill=(16, 22, 18, 255))
    d.ellipse([42, 62, 54, 74], fill=(235, 245, 225, 255))
    d.rectangle([44, 66, 46, 69], fill=(255, 35, 45, 255))
    d.rectangle([50, 66, 52, 69], fill=(255, 35, 45, 255))
    d.rectangle([16, 108, 80, 114], fill=(125, 255, 102, 255))
    d.rectangle([24, 117, 72, 121], fill=(235, 248, 225, 255))
    p3.save(os.path.join(POSTER_TEX, "poster_mothman.png"))

    # 4. SHRIEKVOID — Hot Pink & Electric Cyan Thrash-Shred Guitar Poster
    p4 = Image.new("RGBA", (W, H), (18, 8, 34, 255))
    d = ImageDraw.Draw(p4)
    d.rectangle([2, 2, W - 3, H - 3], outline=(255, 68, 188, 255), width=2)
    draw_spiky_metal_logo(d, W // 2, 6, 86, 36, (255, 82, 198, 255), (65, 245, 255, 255), 404)
    # Jagged Flying-V Metal Electric Guitar + Lightning bolts!
    d.polygon([(22, 106), (48, 76), (76, 108), (58, 112), (48, 94), (36, 112)], fill=(255, 48, 152, 255), outline=(255, 255, 255, 255))
    d.line([(48, 86), (76, 44)], fill=(72, 245, 255, 255), width=6)
    d.polygon([(70, 46), (86, 38), (80, 52)], fill=(255, 48, 152, 255))
    d.line([(16, 54), (32, 70), (22, 76), (34, 90)], fill=(255, 232, 64, 255), width=3)
    d.rectangle([18, 116, 78, 121], fill=(72, 245, 255, 255))
    p4.save(os.path.join(POSTER_TEX, "poster_neon.png"))

    # 5. PUMPKIN REAPER — Heavy Metal Halloween Tour Poster
    p5 = Image.new("RGBA", (W, H), (14, 10, 18, 255))
    d = ImageDraw.Draw(p5)
    d.rectangle([2, 2, W - 3, H - 3], outline=(255, 125, 22, 255), width=2)
    draw_spiky_metal_logo(d, W // 2, 5, 86, 36, (255, 138, 24, 255), (255, 240, 120, 255), 505)
    d.ellipse([20, 50, 76, 102], fill=(235, 96, 16, 255), outline=(45, 16, 8, 255), width=2)
    d.polygon([(30, 68), (44, 63), (42, 76)], fill=(255, 245, 95, 255))
    d.polygon([(66, 68), (52, 63), (54, 76)], fill=(255, 245, 95, 255))
    d.polygon([(28, 84), (36, 92), (44, 86), (48, 94), (52, 86), (60, 92), (68, 84), (62, 96), (34, 96)], fill=(255, 235, 82, 255))
    d.rectangle([14, 109, 82, 114], fill=(255, 125, 22, 255))
    d.rectangle([22, 117, 74, 121], fill=(242, 235, 225, 255))
    p5.save(os.path.join(POSTER_TEX, "poster_horror.png"))

    # 6. HEXCLAW — Pastel-Pink & Black Kawaii-Metal Cat Skull Poster!
    p6 = Image.new("RGBA", (W, H), (22, 12, 28, 255))
    d = ImageDraw.Draw(p6)
    d.rectangle([2, 2, W - 3, H - 3], outline=(255, 148, 205, 255), width=2)
    draw_spiky_metal_logo(d, W // 2, 6, 86, 36, (255, 152, 212, 255), (22, 8, 26, 255), 606)
    d.ellipse([18, 48, 78, 106], outline=(255, 148, 205, 255), width=3)
    # Edgy black cat with glowing hot-pink eyes & spiked collar!
    d.polygon([(28, 68), (32, 46), (44, 62)], fill=(12, 8, 16, 255), outline=(255, 148, 205, 255))
    d.polygon([(68, 68), (64, 46), (52, 62)], fill=(12, 8, 16, 255), outline=(255, 148, 205, 255))
    d.ellipse([26, 58, 70, 98], fill=(12, 8, 16, 255), outline=(255, 148, 205, 255))
    d.polygon([(34, 72), (44, 76), (36, 82)], fill=(255, 72, 178, 255))
    d.polygon([(62, 72), (52, 76), (60, 82)], fill=(255, 72, 178, 255))
    d.rectangle([16, 112, 80, 117], fill=(255, 148, 205, 255))
    p6.save(os.path.join(POSTER_TEX, "poster_skull.png"))


def make_personal_bedroom_textures():
    """Cozy angsty-teenager personal bedroom textures with soft dusty-plum/charcoal + PINK personality!"""
    rng = random.Random(7788)

    # 1. Cozy Teen Bedroom Wall (soft muted dusky-charcoal with subtle dusty-pink stripes & clean baseboard!)
    wall = Image.new("RGBA", (64, 64), (48, 36, 56, 255))
    for y in range(64):
        for x in range(64):
            if y > 54:
                c = (68, 48, 64, 255) if (x % 8 != 0) else (46, 32, 44, 255)  # warm baseboard
            elif y in (53, 54):
                c = (212, 138, 178, 255)  # cute pink trim rail!
            else:
                stripe = (x // 8) % 2 == 0
                base = (56, 42, 66) if stripe else (48, 36, 58)
                n = rng.randint(-3, 3)
                c = (base[0] + n, base[1] + n, base[2] + n, 255)
            wall.putpixel((x, y), c)
    wall.save(os.path.join(PROP_TEX, "bedroom_wall.png"))

    # 2. Cute Pastel-Pink & Black Checkered Teen Bedroom Rug!
    rug = Image.new("RGBA", (64, 64), (242, 152, 198, 255))
    for y in range(64):
        for x in range(64):
            if x < 4 or x >= 60 or y < 4 or y >= 60:
                c = (255, 188, 222, 255) if ((x + y) % 2 == 0) else (225, 118, 172, 255)
            else:
                sq = ((x // 8) + (y // 8)) % 2 == 0
                base = (242, 148, 196) if sq else (46, 32, 54)
                n = rng.randint(-5, 5)
                c = (max(0, min(255, base[0] + n)), max(0, min(255, base[1] + n)), max(0, min(255, base[2] + n)), 255)
            rug.putpixel((x, y), c)
    rug.save(os.path.join(PROP_TEX, "pink_rug.png"))

    # 3. Cozy Pink & Charcoal Plaid Bed Comforter!
    quilt = Image.new("RGBA", (64, 64), (225, 128, 178, 255))
    for y in range(64):
        for x in range(64):
            r, g, b = 212, 116, 168
            if (x % 16) < 4 or (y % 16) < 4:
                r, g, b = 62, 42, 74
            elif (x % 16) == 8 or (y % 16) == 8:
                r, g, b = 255, 212, 236
            n = rng.randint(-4, 4)
            quilt.putpixel((x, y), (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), 255))
    quilt.save(os.path.join(PROP_TEX, "pink_quilt.png"))


def make_phone_audio():
    """Retro wall telephone DTMF dialing tones + crisp handset pickup/hangup clacks!"""
    SR = 22050

    def save_wav(fname, samples):
        with wave.open(os.path.join(AUDIO_DIR, fname), "w") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            buf = bytearray()
            for s in samples:
                v = max(-1.0, min(1.0, s))
                buf.extend(struct.pack("<h", int(v * 32767.0)))
            wf.writeframes(bytes(buf))

    # 1. phone_dial.wav: handset lift click + 4 crisp DTMF tones ("5-5-5-7") + cheerful ring chime!
    dur = 0.85
    n = int(SR * dur)
    out = [0.0] * n
    rng = random.Random(555)
    # Plastic handset pickup click
    for i in range(int(0.05 * SR)):
        t = i / SR
        out[i] += (math.sin(2 * math.pi * 240 * t) * 0.4 + rng.uniform(-1, 1) * 0.25) * math.exp(-t * 75.0)
    # 4 DTMF digits
    dtmf = [(770, 1336), (770, 1336), (770, 1336), (852, 1209)]
    for idx, (f1, f2) in enumerate(dtmf):
        st = int((0.08 + idx * 0.13) * SR)
        ln = int(0.095 * SR)
        for j in range(ln):
            if st + j < n:
                jt = j / SR
                env = min(1.0, jt / 0.006) * min(1.0, (ln / SR - jt) / 0.008)
                out[st + j] += (math.sin(2 * math.pi * f1 * jt) + math.sin(2 * math.pi * f2 * jt)) * 0.24 * env
    # Friendly pickup chime at 0.64s
    st = int(0.64 * SR)
    for j in range(int(0.20 * SR)):
        if st + j < n:
            jt = j / SR
            env = min(1.0, jt / 0.01) * math.exp(-jt * 14.0)
            out[st + j] += (math.sin(2 * math.pi * 660 * jt) * 0.4 + math.sin(2 * math.pi * 990 * jt) * 0.3) * env
    save_wav("phone_dial.wav", out)

    # 2. phone_hangup.wav: satisfying chunky retro handset clunk onto cradle!
    dur2 = 0.18
    n2 = int(SR * dur2)
    out2 = [0.0] * n2
    for i in range(n2):
        t = i / SR
        c1 = math.sin(2 * math.pi * 190 * t) * math.exp(-t * 48.0) * 0.65
        c2 = math.sin(2 * math.pi * 310 * max(0.0, t - 0.045)) * math.exp(-max(0.0, t - 0.045) * 65.0) * (0.45 if t >= 0.045 else 0.0)
        out2[i] = c1 + c2
    save_wav("phone_hangup.wav", out2)


if __name__ == "__main__":
    make_death_metal_posters()
    make_personal_bedroom_textures()
    make_phone_audio()
    print("[OK] Generated 6 unmistakable 96x128 Death Metal posters, pink cozy teen bedroom textures & phone dial/hangup audio!")
