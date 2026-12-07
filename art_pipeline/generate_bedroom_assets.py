#!/usr/bin/env python3
"""
Teenager Gothic Bedroom Textures, Updated Wrapped-Candy Door Emblem, Ceiling Planks,
Pajama Flannel, Night Grass, and 6 Edgy Band/Horror Posters for Sort Anything!
"""

import os
import math
import random
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROP_TEX = os.path.join(BASE_DIR, "assets", "textures", "props")
POSTER_TEX = os.path.join(BASE_DIR, "assets", "textures", "posters")
os.makedirs(PROP_TEX, exist_ok=True)
os.makedirs(POSTER_TEX, exist_ok=True)


def px(img, x, y, color):
    w, h = img.size
    if 0 <= x < w and 0 <= y < h:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            px(img, x, y, color)


def make_updated_gothic_door():
    """Sleek gothic dark-oak door with the wrapped rainbow candy (Screenshot #3 / taffy_squish) as centerpiece!"""
    rng = random.Random(667)
    gdoor = Image.new("RGBA", (64, 64), (42, 28, 36, 255))
    for y in range(64):
        for x in range(64):
            grain = -6 if (x % 12 == 0) else rng.randint(-3, 3)
            c = (max(0, 46 + grain), max(0, 30 + grain), max(0, 42 + grain), 255)
            if x < 4 or x >= 60 or y < 4 or y >= 60:
                c = (24, 22, 30, 255) if ((x + y) % 2 == 0) else (36, 34, 44, 255)
            px(gdoor, x, y, c)

    # Recessed gothic panels
    rect(gdoor, 10, 8, 54, 34, (24, 16, 26, 255))
    rect(gdoor, 12, 10, 52, 32, (52, 34, 48, 255))
    rect(gdoor, 10, 38, 54, 56, (24, 16, 26, 255))
    rect(gdoor, 12, 40, 52, 54, (50, 31, 46, 255))

    # Forged iron hinge straps
    rect(gdoor, 4, 14, 15, 17, (22, 20, 28, 255))
    rect(gdoor, 4, 45, 15, 48, (22, 20, 28, 255))

    # Iconic wrapped pastel-rainbow candy emblem (matching Screenshot #3!) centered in upper panel (y=15..27, x=17..47)
    # Left twisted wrapper flare (white/silver)
    for dy in range(-5, 6):
        w = max(1, abs(dy) + 1)
        for dx in range(w):
            px(gdoor, 18 + dx, 21 + dy, (242, 245, 252, 255))
    rect(gdoor, 22, 19, 25, 24, (222, 228, 240, 255))  # left pinch

    # Right twisted wrapper flare
    for dy in range(-5, 6):
        w = max(1, abs(dy) + 1)
        for dx in range(w):
            px(gdoor, 45 - dx, 21 + dy, (242, 245, 252, 255))
    rect(gdoor, 39, 19, 42, 24, (222, 228, 240, 255))  # right pinch

    # Candy square body with dark outline + pastel rainbow vertical stripes + glossy white shine!
    rect(gdoor, 24, 15, 40, 28, (46, 30, 54, 255))  # crisp dark outline
    stripes = [
        (25, 27, (255, 182, 212, 255)),  # pastel pink
        (27, 29, (255, 244, 150, 255)),  # pastel yellow
        (29, 32, (160, 238, 255, 255)),  # pastel cyan
        (32, 34, (192, 255, 188, 255)),  # pastel mint
        (34, 36, (228, 194, 255, 255)),  # pastel lavender
        (36, 39, (255, 218, 156, 255)),  # pastel peach
    ]
    for sx0, sx1, scol in stripes:
        rect(gdoor, sx0, 16, sx1, 27, scol)
    # Glossy white horizontal highlight bar near top (just like Screenshot #3!)
    rect(gdoor, 25, 18, 39, 20, (255, 255, 255, 255))

    gdoor.save(os.path.join(PROP_TEX, "gothic_door_halloween.png"))


def make_bedroom_surfaces():
    rng = random.Random(2026)

    # 1. Detailed Coffered Plank Ceiling (64x64)
    ceil = Image.new("RGBA", (64, 64), (34, 24, 30, 255))
    for y in range(64):
        plank_id = y // 8
        tone = (-4 if plank_id % 2 == 0 else 4) + ((plank_id * 3) % 5) - 2
        for x in range(64):
            if y % 8 == 0:
                c = (18, 12, 18, 255)  # plank seam groove
            elif y % 8 == 1:
                c = (48 + tone, 35 + tone, 42 + tone, 255)  # bevel highlight
            else:
                g = int(math.sin(x * 0.18 + plank_id * 1.7) * 3) + rng.randint(-2, 2)
                c = (max(0, 38 + tone + g), max(0, 26 + tone + g), max(0, 34 + tone + g), 255)
            # Subtle wood nail dots near plank joints
            if (x == 3 or x == 35) and (y % 8 == 4):
                c = (20, 14, 18, 255)
            px(ceil, x, y, c)
    ceil.save(os.path.join(PROP_TEX, "ceiling_planks.png"))

    # 2. Comfy Flannel Pajama Plaid (64x64 — deep indigo, violet, lavender & warm pumpkin accent stripes!)
    pj = Image.new("RGBA", (64, 64), (58, 38, 92, 255))
    for y in range(64):
        for x in range(64):
            r, g, b = 56, 38, 90
            if (x % 16) < 4:
                r += 24; g += 14; b += 34
            if (y % 16) < 4:
                r += 20; g += 12; b += 30
            if (x % 16) == 8 or (y % 16) == 8:
                r, g, b = 175, 118, 225  # soft lavender plaid pinstripe
            if (x % 32) == 12 and (y % 32) == 12:
                r, g, b = 255, 180, 90   # tiny cozy star/dot
            n = rng.randint(-4, 4)
            px(pj, x, y, (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), 255))
    pj.save(os.path.join(PROP_TEX, "pajama_plaid.png"))

    # 3. Cozy Halloween Bedroom Quilt (64x64)
    quilt = Image.new("RGBA", (64, 64), (52, 26, 74, 255))
    for y in range(64):
        for x in range(64):
            bx, by = x // 16, y // 16
            if (bx + by) % 2 == 0:
                base = (68, 32, 96)
            else:
                base = (44, 24, 64)
            if x % 16 == 0 or y % 16 == 0:
                base = (28, 16, 40)
            elif (x % 16 == 8 and y % 16 == 8):
                base = (235, 128, 42)  # little orange stitched star in each quilt square!
            n = rng.randint(-4, 4)
            px(quilt, x, y, (max(0, min(255, base[0] + n)), max(0, min(255, base[1] + n)), max(0, min(255, base[2] + n)), 255))
    quilt.save(os.path.join(PROP_TEX, "bed_quilt.png"))

    # 4. Dark Moonlit Night Grass (64x64)
    grass = Image.new("RGBA", (64, 64), (16, 36, 28, 255))
    for y in range(64):
        for x in range(64):
            blade = rng.randint(-8, 12)
            r = max(6, 16 + blade // 2)
            g = max(16, 42 + blade)
            b = max(14, 32 + blade // 2)
            if rng.random() < 0.08:
                r += 10; g += 18; b += 14  # moonlit wet rain sheen on grass tips
            px(grass, x, y, (r, g, b, 255))
    grass.save(os.path.join(PROP_TEX, "grass_night.png"))

    # 5. Polished 3D Hallway Wood Sign Plaque (64x32)
    sign = Image.new("RGBA", (64, 32), (62, 38, 26, 255))
    for y in range(32):
        for x in range(64):
            if x < 2 or x >= 62 or y < 2 or y >= 30:
                c = (165, 128, 52, 255)  # brass frame
            elif x < 4 or x >= 60 or y < 4 or y >= 28:
                c = (36, 20, 14, 255)
            else:
                g = rng.randint(-4, 4)
                c = (64 + g, 40 + g, 28 + g, 255)
            px(sign, x, y, c)
    sign.save(os.path.join(PROP_TEX, "wood_sign.png"))


def make_teen_posters():
    """Generate 6 awesome edgy pixel-art teenager band, punk & horror bedroom posters (48x64)!"""
    # 1. CRYPT CRAWLERS — Punk Skull & Lightning Band Poster
    p1 = Image.new("RGBA", (48, 64), (18, 12, 26, 255))
    d = ImageDraw.Draw(p1)
    d.rectangle([2, 2, 45, 61], outline=(230, 52, 96, 255), width=2)
    # Bold lightning bolt behind skull
    d.polygon([(30, 8), (18, 30), (26, 30), (16, 52), (34, 26), (26, 26)], fill=(255, 224, 52, 255))
    # Punk skull
    d.ellipse([14, 16, 34, 36], fill=(238, 234, 228, 255), outline=(20, 12, 24, 255))
    d.rectangle([18, 32, 30, 40], fill=(238, 234, 228, 255))
    d.rectangle([17, 23, 22, 28], fill=(20, 12, 26, 255))
    d.rectangle([26, 23, 31, 28], fill=(20, 12, 26, 255))
    d.rectangle([23, 28, 25, 31], fill=(20, 12, 26, 255))
    # Spiky magenta mohawk!
    for mx in range(18, 31, 3):
        d.polygon([(mx, 17), (mx + 1, 9), (mx + 3, 17)], fill=(245, 42, 130, 255))
    # Band logo bars at bottom
    d.rectangle([6, 48, 41, 52], fill=(235, 52, 96, 255))
    d.rectangle([10, 54, 37, 57], fill=(240, 240, 248, 255))
    p1.save(os.path.join(POSTER_TEX, "poster_crypt.png"))

    # 2. VAMPIRE STATIC — Goth Crimson Moon & Bats Poster
    p2 = Image.new("RGBA", (48, 64), (24, 8, 18, 255))
    d = ImageDraw.Draw(p2)
    d.rectangle([2, 2, 45, 61], outline=(185, 28, 48, 255), width=2)
    d.ellipse([9, 10, 39, 40], fill=(215, 32, 48, 255))  # blood moon
    # Silhouette gothic castle spire
    d.polygon([(12, 48), (18, 28), (24, 36), (30, 22), (36, 48)], fill=(18, 8, 18, 255))
    # Tiny bats flying across blood moon
    for bx, by in [(16, 18), (28, 14), (22, 24)]:
        d.line([(bx - 4, by), (bx, by + 2), (bx + 4, by)], fill=(18, 8, 18, 255), width=2)
    d.rectangle([7, 51, 40, 55], fill=(235, 228, 230, 255))
    d.rectangle([13, 57, 34, 59], fill=(215, 32, 48, 255))
    p2.save(os.path.join(POSTER_TEX, "poster_vampire.png"))

    # 3. MOTHMAN TOUR '99 — Acid Green Cryptid Indie Rock Poster
    p3 = Image.new("RGBA", (48, 64), (14, 24, 20, 255))
    d = ImageDraw.Draw(p3)
    d.rectangle([2, 2, 45, 61], outline=(110, 245, 118, 255), width=2)
    # Moth wings
    d.polygon([(24, 24), (6, 14), (10, 36), (24, 34)], fill=(52, 168, 92, 255))
    d.polygon([(24, 24), (42, 14), (38, 36), (24, 34)], fill=(52, 168, 92, 255))
    d.ellipse([19, 16, 29, 38], fill=(22, 30, 26, 255))
    # Glowing red cryptid eyes!
    d.rectangle([21, 20, 23, 22], fill=(255, 45, 45, 255))
    d.rectangle([25, 20, 27, 22], fill=(255, 45, 45, 255))
    d.rectangle([8, 45, 39, 49], fill=(125, 255, 130, 255))
    d.rectangle([12, 52, 35, 55], fill=(235, 248, 225, 255))
    p3.save(os.path.join(POSTER_TEX, "poster_mothman.png"))

    # 4. NEON NECROPOLIS — Synthwave Electric Guitar Poster
    p4 = Image.new("RGBA", (48, 64), (20, 10, 44, 255))
    d = ImageDraw.Draw(p4)
    for y in range(38, 60, 4):
        d.line([(3, y), (44, y)], fill=(235, 55, 195, 255), width=1)
    d.ellipse([12, 10, 36, 34], fill=(255, 115, 42, 255))
    # Diagonal electric guitar silhouette
    d.line([(12, 50), (36, 12)], fill=(72, 245, 255, 255), width=4)
    d.polygon([(8, 44), (20, 40), (24, 54), (10, 56)], fill=(255, 45, 145, 255))
    d.rectangle([2, 2, 45, 61], outline=(72, 245, 255, 255), width=2)
    p4.save(os.path.join(POSTER_TEX, "poster_neon.png"))

    # 5. MIDNIGHT VHS HORROR — Retro Slasher/Pumpkin Movie Poster
    p5 = Image.new("RGBA", (48, 64), (14, 14, 22, 255))
    d = ImageDraw.Draw(p5)
    d.rectangle([2, 2, 45, 61], outline=(255, 138, 24, 255), width=2)
    d.ellipse([11, 18, 37, 42], fill=(242, 118, 20, 255))
    d.rectangle([22, 13, 26, 19], fill=(64, 145, 52, 255))
    # Evil glowing jack-o-lantern eyes & jagged grin
    d.polygon([(16, 26), (21, 23), (21, 29)], fill=(255, 242, 110, 255))
    d.polygon([(32, 26), (27, 23), (27, 29)], fill=(255, 242, 110, 255))
    d.rectangle([16, 33, 32, 37], fill=(255, 235, 95, 255))
    d.rectangle([6, 48, 41, 52], fill=(255, 138, 24, 255))
    d.rectangle([12, 54, 35, 57], fill=(240, 235, 225, 255))
    p5.save(os.path.join(POSTER_TEX, "poster_horror.png"))

    # 6. HEX CATS — Edgy Black Cat & Pentagram-Star Skate Poster
    p6 = Image.new("RGBA", (48, 64), (32, 18, 48, 255))
    d = ImageDraw.Draw(p6)
    d.rectangle([2, 2, 45, 61], outline=(255, 205, 65, 255), width=2)
    d.ellipse([8, 12, 40, 44], outline=(255, 205, 65, 255), width=2)
    # Edgy black cat head silhouette with glowing yellow eyes
    d.polygon([(14, 24), (16, 13), (22, 21)], fill=(16, 12, 22, 255))
    d.polygon([(34, 24), (32, 13), (26, 21)], fill=(16, 12, 22, 255))
    d.ellipse([14, 19, 34, 38], fill=(16, 12, 22, 255))
    d.rectangle([18, 25, 22, 28], fill=(255, 225, 55, 255))
    d.rectangle([26, 25, 30, 28], fill=(255, 225, 55, 255))
    d.rectangle([8, 49, 39, 53], fill=(255, 205, 65, 255))
    d.rectangle([14, 55, 34, 58], fill=(210, 125, 255, 255))
    p6.save(os.path.join(POSTER_TEX, "poster_skull.png"))


if __name__ == "__main__":
    make_updated_gothic_door()
    make_bedroom_surfaces()
    make_teen_posters()
    print("[OK] Generated updated wrapped-candy gothic door, ceiling planks, pajama plaid, quilt, night grass, wood sign & 6 teen band posters!")
