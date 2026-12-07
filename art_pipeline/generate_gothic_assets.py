#!/usr/bin/env python3
"""
Gothic Room, Creatures, CRT TV, Trick-or-Treater & 18 Collectible Trinket Pixel-Art Texture Generator
for Sort Anything! (Halloween Candy Edition — Gothic Update).
"""

import os
import math
import random
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(BASE_DIR, "assets", "textures")
PROP_TEX = os.path.join(TEX_DIR, "props")
TRINKET_TEX = os.path.join(TEX_DIR, "trinkets")

for d in (PROP_TEX, TRINKET_TEX):
    os.makedirs(d, exist_ok=True)


def px(img, x, y, color):
    w, h = img.size
    if 0 <= x < w and 0 <= y < h:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            px(img, x, y, color)


def save_tex(img, path):
    img.save(path)


def make_gothic_surfaces():
    rng = random.Random(666)

    # 1. Creepy Mossy Cobblestone Brick Floor (64x64)
    brick = Image.new("RGBA", (64, 64), (28, 22, 34, 255))
    brick_h = 8
    brick_w = 16
    for row in range(8):
        offset = (brick_w // 2) if (row % 2 == 1) else 0
        for col in range(-1, 5):
            bx = col * brick_w + offset
            by = row * brick_h
            # Slight brick color variation (weathered dark plum-slate & charcoal)
            tone = rng.randint(-8, 10)
            mossy = rng.random() < 0.18
            base = (48 + tone, 42 + tone, 58 + tone, 255)
            hi = (64 + tone, 56 + tone, 76 + tone, 255)
            lo = (32 + tone, 28 + tone, 40 + tone, 255)
            for y in range(by + 1, by + brick_h):
                for x in range(bx + 1, bx + brick_w):
                    wx, wy = x % 64, y % 64
                    if y == by + 1:
                        c = hi
                    elif y == by + brick_h - 1:
                        c = lo
                    else:
                        n = rng.randint(-4, 4)
                        c = (max(0, base[0] + n), max(0, base[1] + n), max(0, base[2] + n), 255)
                    if mossy and rng.random() < 0.25:
                        c = (38, 68, 42, 255)  # eerie dark moss pixel!
                    px(brick, wx, wy, c)
    save_tex(brick, os.path.join(PROP_TEX, "creepy_brick_floor.png"))

    # 2. Dark Gothic Victorian Wall with subtle damask & dark wood wainscoting (64x64)
    wall = Image.new("RGBA", (64, 64), (24, 18, 34, 255))
    for y in range(64):
        for x in range(64):
            if y > 48:
                # Dark espresso wainscoting panels
                c = (34, 24, 28, 255) if (x % 8 != 0) else (20, 14, 18, 255)
            elif y in (47, 48):
                c = (58, 44, 52, 255)  # chair rail molding
            else:
                # Moody dark charcoal-plum stripes with faint gothic diamond motifs
                stripe = (x // 8) % 2 == 0
                c = (30, 22, 44, 255) if stripe else (23, 17, 35, 255)
                if ((x % 16 == 4) and (y % 16 == 8)) or ((x % 16 == 12) and (y % 16 == 0)):
                    c = (44, 32, 62, 255)
                elif rng.random() < 0.04:
                    c = (max(0, c[0] - 5), max(0, c[1] - 5), max(0, c[2] - 5), 255)
            px(wall, x, y, c)
    save_tex(wall, os.path.join(PROP_TEX, "gothic_wall.png"))

    # 3. Dark Gothic Apothecary Wood (64x64)
    dwood = Image.new("RGBA", (64, 64), (58, 36, 28, 255))
    for y in range(64):
        plank = -5 if (y // 16) % 2 == 0 else 4
        for x in range(64):
            if y % 16 == 0:
                c = (28, 16, 14, 255)
            else:
                g = int(math.sin(x * 0.22 + (y // 16) * 2.1) * 4) + rng.randint(-3, 3)
                c = (max(0, 62 + plank + g), max(0, 38 + plank + g), max(0, 30 + plank + g), 255)
            px(dwood, x, y, c)
    save_tex(dwood, os.path.join(PROP_TEX, "dark_wood.png"))

    # 4. Translucent Pixel-Art Spiderweb (64x64 RGBA)
    web = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    draw = ImageDraw.Draw(web)
    # Corner anchor at (0, 0) fanning out!
    spokes = 7
    for i in range(spokes):
        ang = (i / (spokes - 1)) * (math.pi * 0.5)
        ex = int(math.cos(ang) * 63)
        ey = int(math.sin(ang) * 63)
        draw.line([(0, 0), (ex, ey)], fill=(220, 225, 240, 175), width=1)
    # Concentric sagging web rings
    for r in (12, 22, 33, 45, 57):
        pts = []
        for i in range(spokes):
            ang = (i / (spokes - 1)) * (math.pi * 0.5)
            pts.append((int(math.cos(ang) * r), int(math.sin(ang) * r)))
        for i in range(len(pts) - 1):
            mx = (pts[i][0] + pts[i + 1][0]) // 2 - 2
            my = (pts[i][1] + pts[i + 1][1]) // 2 - 2
            draw.line([pts[i], (mx, my), pts[i + 1]], fill=(210, 218, 238, 145), width=1)
    save_tex(web, os.path.join(PROP_TEX, "spiderweb.png"))

    # 5. Sleek Gothic Halloween Candy Door Panel (64x64 — refined, gothic, clean candy-jar emblem!)
    gdoor = Image.new("RGBA", (64, 64), (42, 28, 36, 255))
    for y in range(64):
        for x in range(64):
            # Dark weathered oak planks
            grain = -6 if (x % 12 == 0) else rng.randint(-3, 3)
            c = (max(0, 46 + grain), max(0, 30 + grain), max(0, 42 + grain), 255)
            # Wrought-iron outer border frame
            if x < 4 or x >= 60 or y < 4 or y >= 60:
                c = (24, 22, 30, 255) if ((x + y) % 2 == 0) else (36, 34, 44, 255)
            px(gdoor, x, y, c)
    # Recessed gothic arched panel border
    rect(gdoor, 10, 8, 54, 34, (24, 16, 26, 255))
    rect(gdoor, 12, 10, 52, 32, (56, 36, 52, 255))
    rect(gdoor, 10, 38, 54, 56, (24, 16, 26, 255))
    rect(gdoor, 12, 40, 52, 54, (52, 32, 48, 255))
    # Forged iron hinge straps across left side
    rect(gdoor, 4, 14, 16, 17, (22, 20, 28, 255))
    rect(gdoor, 4, 45, 16, 48, (22, 20, 28, 255))
    # Clean glowing stained-glass candy-jar emblem centered in upper panel!
    rect(gdoor, 25, 14, 39, 29, (34, 24, 46, 255))
    rect(gdoor, 27, 13, 37, 15, (205, 165, 65, 255))  # brass jar lid
    rect(gdoor, 26, 16, 38, 28, (95, 135, 165, 255))  # glass jar body
    # Colorful tiny candy pixels visible INSIDE the emblem jar!
    for cx, cy, col in [
        (28, 24, (255, 125, 20, 255)), (31, 24, (255, 65, 155, 255)), (34, 24, (85, 240, 95, 255)),
        (28, 21, (255, 225, 45, 255)), (31, 21, (65, 220, 255, 255)), (34, 21, (195, 85, 255, 255)),
        (29, 18, (255, 85, 75, 255)), (33, 18, (255, 195, 45, 255)),
    ]:
        rect(gdoor, cx, cy, cx + 2, cy + 2, col)
    save_tex(gdoor, os.path.join(PROP_TEX, "gothic_door_halloween.png"))

    # 6. Wrought Iron & Brass Jar Lid textures
    iron = Image.new("RGBA", (32, 32), (28, 26, 36, 255))
    for y in range(32):
        for x in range(32):
            v = rng.randint(-6, 6)
            px(iron, x, y, (max(0, 32 + v), max(0, 30 + v), max(0, 40 + v), 255))
    save_tex(iron, os.path.join(PROP_TEX, "gothic_iron.png"))

    lid = Image.new("RGBA", (32, 32), (195, 152, 58, 255))
    for y in range(32):
        for x in range(32):
            if y < 10:
                c = (225, 182, 78, 255) if ((x + y) % 2 == 0) else (188, 142, 48, 255)
            elif y < 22:
                c = (158, 112, 36, 255) if (x % 2 == 0) else (132, 92, 28, 255)
            else:
                c = (178, 128, 76, 255) if ((x + y) % 3 != 0) else (148, 102, 56, 255)  # cork base
            px(lid, x, y, c)
    save_tex(lid, os.path.join(PROP_TEX, "jar_lid_brass.png"))


def make_creatures_and_props():
    rng = random.Random(1313)

    # 1. Animatronic Frankenstein Face & Suit
    fface = Image.new("RGBA", (32, 32), (102, 168, 78, 255))
    for y in range(32):
        for x in range(32):
            if y < 7:
                # Flat jagged black Frankenstein hair!
                if y < 5 or (x % 4 < 2):
                    px(fface, x, y, (22, 20, 28, 255))
                else:
                    px(fface, x, y, (98, 162, 74, 255))
            else:
                v = rng.randint(-6, 6)
                px(fface, x, y, (max(0, 102 + v), max(0, 168 + v), max(0, 78 + v), 255))
    # Forehead scar stitches
    rect(fface, 8, 9, 24, 10, (42, 58, 38, 255))
    for sx in (10, 14, 18, 22):
        rect(fface, sx, 8, sx + 1, 11, (32, 34, 32, 255))
    # Heavy brow + eerie glowing yellow-green eyes!
    rect(fface, 6, 13, 26, 15, (58, 105, 48, 255))
    rect(fface, 8, 15, 13, 18, (215, 255, 75, 255))
    rect(fface, 19, 15, 24, 18, (215, 255, 75, 255))
    rect(fface, 10, 16, 12, 18, (18, 24, 18, 255))
    rect(fface, 20, 16, 22, 18, (18, 24, 18, 255))
    # Stitched grumpy-cute mouth
    rect(fface, 10, 24, 22, 26, (34, 48, 32, 255))
    for mx in (12, 15, 18, 20):
        px(fface, mx, 23, (22, 30, 22, 255))
        px(fface, mx, 26, (22, 30, 22, 255))
    save_tex(fface, os.path.join(PROP_TEX, "frank_face.png"))

    fsuit = Image.new("RGBA", (32, 32), (38, 36, 48, 255))
    for y in range(32):
        for x in range(32):
            v = rng.randint(-5, 5)
            px(fsuit, x, y, (max(0, 40 + v), max(0, 38 + v), max(0, 52 + v), 255))
    rect(fsuit, 12, 0, 20, 14, (78, 52, 88, 255))  # purple spooky shirt under jacket!
    rect(fsuit, 15, 14, 17, 32, (24, 22, 30, 255))
    save_tex(fsuit, os.path.join(PROP_TEX, "frank_suit.png"))

    # 2. Retro CRT TV Casing (32x32 dark plastic & faux woodgrain!)
    crt = Image.new("RGBA", (32, 32), (42, 38, 44, 255))
    for y in range(32):
        for x in range(32):
            if y < 5 or y >= 27 or x < 3 or x >= 29:
                # 1980s faux walnut woodgrain outer case
                g = (x + y * 2) % 4 * 4
                px(crt, x, y, (88 + g, 54 + g, 34 + g, 255))
            else:
                v = rng.randint(-4, 4)
                px(crt, x, y, (44 + v, 42 + v, 48 + v, 255))
    # Little retro dial knobs on right bezel
    rect(crt, 24, 9, 28, 13, (175, 172, 168, 255))
    rect(crt, 24, 15, 28, 19, (175, 172, 168, 255))
    rect(crt, 24, 21, 28, 25, (215, 55, 45, 255))  # red power button
    save_tex(crt, os.path.join(PROP_TEX, "crt_casing.png"))

    # 3. Spider & Rat Textures
    sp = Image.new("RGBA", (32, 32), (22, 18, 28, 255))
    for y in range(32):
        for x in range(32):
            c = (28, 22, 38, 255) if ((x + y) % 2 == 0) else (18, 14, 24, 255)
            px(sp, x, y, c)
    # 4 bright spooky-cute crimson pixel eyes!
    for ex in (9, 13, 18, 22):
        rect(sp, ex, 12, ex + 2, 14, (255, 42, 65, 255))
    # Purple hourglass pixel mark on back
    rect(sp, 14, 20, 18, 24, (185, 52, 245, 255))
    save_tex(sp, os.path.join(PROP_TEX, "spider_tex.png"))

    rat = Image.new("RGBA", (32, 32), (96, 92, 102, 255))
    for y in range(32):
        for x in range(32):
            v = rng.randint(-7, 7)
            px(rat, x, y, (max(0, 98 + v), max(0, 94 + v), max(0, 104 + v), 255))
    # Pink nose & ears area
    rect(rat, 13, 22, 19, 27, (235, 150, 165, 255))
    rect(rat, 9, 13, 12, 16, (18, 16, 22, 255))
    rect(rat, 20, 13, 23, 16, (18, 16, 22, 255))
    px(rat, 10, 14, (255, 255, 255, 255))
    px(rat, 21, 14, (255, 255, 255, 255))
    save_tex(rat, os.path.join(PROP_TEX, "rat_tex.png"))

    # 4. Trick-or-Treater Kid Happy Smiling Face + Costume Texture
    kface = Image.new("RGBA", (32, 32), (245, 204, 172, 255))
    rect(kface, 0, 0, 32, 7, (72, 44, 30, 255))  # bangs
    # Happy twinkling pixel eyes!
    rect(kface, 8, 11, 12, 16, (28, 22, 34, 255))
    rect(kface, 20, 11, 24, 16, (28, 22, 34, 255))
    px(kface, 9, 12, (255, 255, 255, 255))
    px(kface, 21, 12, (255, 255, 255, 255))
    # Big rosy happy cheeks!
    rect(kface, 5, 17, 9, 19, (255, 138, 158, 255))
    rect(kface, 23, 17, 27, 19, (255, 138, 158, 255))
    # Huge joyful ':D' smile!
    rect(kface, 10, 20, 22, 22, (255, 255, 255, 255))
    rect(kface, 11, 22, 21, 25, (225, 72, 95, 255))
    rect(kface, 12, 25, 20, 26, (165, 42, 65, 255))
    save_tex(kface, os.path.join(PROP_TEX, "kid_face_happy.png"))

    kcostume = Image.new("RGBA", (32, 32), (92, 42, 152, 255))
    for y in range(32):
        for x in range(32):
            c = (98, 46, 162, 255) if ((x // 4 + y // 4) % 2 == 0) else (78, 34, 136, 255)
            if y in (12, 13):
                c = (255, 168, 32, 255)  # golden witch belt!
            px(kcostume, x, y, c)
    save_tex(kcostume, os.path.join(PROP_TEX, "kid_costume.png"))


def make_trinket_icons():
    """Generates 18 distinct, super charming 64x64 pixel-art Halloween Trinket icons
    (each with a tiny metallic top eyelet loop so they hang naturally on chains in the Binder!)."""

    def new_canvas():
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        # Tiny brass eyelet ring at top center (16, 3)
        d.ellipse([13, 1, 19, 6], outline=(228, 194, 96, 255), width=2)
        return img, d

    def save_trinket(tid, img):
        save_tex(img.resize((64, 64), Image.NEAREST), os.path.join(TRINKET_TEX, f"{tid}.png"))

    # 1. Tin Bat Charm
    img, d = new_canvas()
    d.polygon([(3, 14), (10, 11), (13, 15), (16, 12), (19, 15), (22, 11), (29, 14), (24, 22), (19, 19), (16, 23), (13, 19), (8, 22)], fill=(58, 52, 78, 255), outline=(22, 18, 32, 255))
    d.rectangle([13, 15, 14, 16], fill=(255, 225, 55, 255))
    d.rectangle([18, 15, 19, 16], fill=(255, 225, 55, 255))
    save_trinket("tin_bat", img)

    # 2. Brass Skeleton Key
    img, d = new_canvas()
    d.ellipse([10, 6, 22, 17], outline=(238, 192, 68, 255), width=3)
    d.rectangle([14, 16, 18, 29], fill=(238, 192, 68, 255))
    d.rectangle([18, 22, 24, 24], fill=(215, 168, 48, 255))
    d.rectangle([18, 26, 22, 28], fill=(215, 168, 48, 255))
    save_trinket("skeleton_key", img)

    # 3. Tiny Witch Hat Pin
    img, d = new_canvas()
    d.polygon([(16, 6), (8, 22), (24, 22)], fill=(78, 38, 138, 255), outline=(28, 14, 48, 255))
    d.ellipse([4, 20, 28, 27], fill=(64, 28, 118, 255), outline=(28, 14, 48, 255))
    d.rectangle([10, 18, 22, 21], fill=(255, 145, 28, 255))
    d.rectangle([14, 18, 18, 21], fill=(255, 230, 68, 255))
    save_trinket("witch_hat", img)

    # 4. Glowing Mini Jack-o'-Lantern
    img, d = new_canvas()
    d.rectangle([15, 6, 17, 10], fill=(75, 148, 48, 255))
    d.ellipse([6, 9, 26, 27], fill=(248, 122, 18, 255), outline=(95, 38, 10, 255))
    d.polygon([(11, 14), (14, 17), (10, 17)], fill=(255, 242, 95, 255))
    d.polygon([(21, 14), (22, 17), (18, 17)], fill=(255, 242, 95, 255))
    d.rectangle([10, 20, 22, 23], fill=(255, 242, 95, 255))
    save_trinket("mini_pumpkin", img)

    # 5. Silver Crescent Moon
    img, d = new_canvas()
    d.ellipse([6, 7, 26, 27], fill=(220, 232, 252, 255), outline=(112, 128, 165, 255))
    d.ellipse([13, 6, 29, 24], fill=(0, 0, 0, 0))
    d.rectangle([20, 12, 22, 14], fill=(255, 235, 95, 255))  # tiny hanging star!
    save_trinket("crescent_moon", img)

    # 6. Mini Crystal Ball
    img, d = new_canvas()
    d.ellipse([7, 7, 25, 25], fill=(125, 215, 255, 255), outline=(65, 92, 175, 255))
    d.ellipse([10, 10, 16, 15], fill=(235, 250, 255, 255))
    d.rectangle([10, 24, 22, 29], fill=(195, 145, 48, 255), outline=(72, 45, 18, 255))
    save_trinket("crystal_ball", img)

    # 7. Ghost Bell Charm
    img, d = new_canvas()
    d.pieslice([7, 7, 25, 26], 180, 360, fill=(245, 242, 255, 255), outline=(115, 105, 155, 255))
    d.rectangle([7, 16, 25, 24], fill=(245, 242, 255, 255), outline=(115, 105, 155, 255))
    d.ellipse([13, 24, 19, 29], fill=(245, 202, 58, 255))
    d.rectangle([12, 14, 14, 17], fill=(35, 25, 48, 255))
    d.rectangle([18, 14, 20, 17], fill=(35, 25, 48, 255))
    save_trinket("ghost_bell", img)

    # 8. Black Cat Medallion
    img, d = new_canvas()
    d.ellipse([6, 7, 26, 27], fill=(225, 178, 52, 255), outline=(98, 65, 18, 255))
    d.polygon([(10, 11), (13, 15), (9, 16)], fill=(32, 26, 44, 255))
    d.polygon([(22, 11), (23, 16), (19, 15)], fill=(32, 26, 44, 255))
    d.ellipse([9, 13, 23, 25], fill=(32, 26, 44, 255))
    d.rectangle([12, 17, 14, 19], fill=(125, 255, 72, 255))
    d.rectangle([18, 17, 20, 19], fill=(125, 255, 72, 255))
    save_trinket("black_cat_coin", img)

    # 9. Jarred Firefly Vial
    img, d = new_canvas()
    d.rectangle([12, 6, 20, 10], fill=(168, 112, 62, 255))
    d.rounded_rectangle([8, 10, 24, 28], radius=4, fill=(48, 72, 96, 220), outline=(175, 220, 248, 255))
    for fx, fy in [(13, 16), (19, 19), (14, 23), (18, 14)]:
        d.rectangle([fx, fy, fx + 2, fy + 2], fill=(225, 255, 85, 255))
    save_trinket("firefly_vial", img)

    # 10. Marshmallow Ghost Plush Tag
    img, d = new_canvas()
    d.ellipse([8, 7, 24, 22], fill=(255, 250, 255, 255))
    d.rectangle([8, 14, 24, 26], fill=(255, 250, 255, 255))
    d.rectangle([11, 13, 13, 16], fill=(32, 26, 48, 255))
    d.rectangle([19, 13, 21, 16], fill=(32, 26, 48, 255))
    d.rectangle([9, 17, 11, 19], fill=(255, 150, 185, 255))
    d.rectangle([21, 17, 23, 19], fill=(255, 150, 185, 255))
    save_trinket("ghost_plush", img)

    # 11. Tiny Spellbook Locket
    img, d = new_canvas()
    d.rectangle([7, 7, 25, 28], fill=(128, 38, 148, 255), outline=(42, 16, 56, 255))
    d.rectangle([7, 7, 11, 28], fill=(82, 22, 102, 255))
    d.polygon([(17, 12), (21, 17), (17, 22), (13, 17)], fill=(255, 222, 65, 255))
    save_trinket("spellbook_locket", img)

    # 12. Candy Corn Enamel Pin
    img, d = new_canvas()
    d.polygon([(16, 6), (6, 27), (26, 27)], fill=(255, 215, 28, 255))
    d.polygon([(16, 6), (9, 20), (23, 20)], fill=(255, 125, 18, 255))
    d.polygon([(16, 6), (12, 13), (20, 13)], fill=(255, 252, 240, 255))
    d.polygon([(16, 6), (6, 27), (26, 27)], outline=(235, 195, 72, 255))
    save_trinket("candycorn_pin", img)

    # 13. Poison Apple Bead
    img, d = new_canvas()
    d.ellipse([7, 10, 25, 28], fill=(215, 32, 58, 255), outline=(88, 12, 28, 255))
    d.polygon([(8, 12), (24, 12), (22, 19), (18, 16), (15, 21), (11, 16)], fill=(115, 248, 72, 255))
    d.rectangle([15, 6, 17, 11], fill=(118, 72, 34, 255))
    save_trinket("poison_apple", img)

    # 14. Vampire Fang Pendant
    img, d = new_canvas()
    d.rectangle([8, 8, 24, 13], fill=(195, 24, 48, 255))
    d.polygon([(9, 13), (14, 13), (11, 27)], fill=(250, 248, 255, 255), outline=(120, 112, 135, 255))
    d.polygon([(18, 13), (23, 13), (21, 27)], fill=(250, 248, 255, 255), outline=(120, 112, 135, 255))
    save_trinket("vampire_fang", img)

    # 15. Spiderweb Filigree Coin
    img, d = new_canvas()
    d.ellipse([6, 7, 26, 27], fill=(195, 205, 222, 255), outline=(72, 78, 98, 255))
    d.line([(16, 8), (16, 26)], fill=(65, 70, 90, 255), width=1)
    d.line([(7, 17), (25, 17)], fill=(65, 70, 90, 255), width=1)
    d.line([(10, 11), (22, 23)], fill=(65, 70, 90, 255), width=1)
    d.line([(22, 11), (10, 23)], fill=(65, 70, 90, 255), width=1)
    d.ellipse([11, 12, 21, 22], outline=(65, 70, 90, 255))
    save_trinket("web_filigree", img)

    # 16. Mini Cauldron Charm
    img, d = new_canvas()
    d.ellipse([6, 11, 26, 28], fill=(38, 36, 48, 255), outline=(18, 16, 24, 255))
    d.ellipse([8, 9, 24, 15], fill=(82, 248, 95, 255))
    d.ellipse([11, 6, 15, 10], fill=(145, 255, 125, 255))
    d.ellipse([17, 7, 20, 10], fill=(145, 255, 125, 255))
    save_trinket("mini_cauldron", img)

    # 17. Neon Skull Keychain
    img, d = new_canvas()
    d.ellipse([7, 7, 25, 22], fill=(178, 62, 252, 255), outline=(52, 18, 82, 255))
    d.rectangle([10, 19, 22, 27], fill=(178, 62, 252, 255), outline=(52, 18, 82, 255))
    d.rectangle([10, 12, 14, 16], fill=(115, 255, 65, 255))
    d.rectangle([18, 12, 22, 16], fill=(115, 255, 65, 255))
    d.rectangle([12, 22, 14, 26], fill=(115, 255, 65, 255))
    d.rectangle([18, 22, 20, 26], fill=(115, 255, 65, 255))
    save_trinket("neon_skull", img)

    # 18. Amber Moth Brooch
    img, d = new_canvas()
    d.polygon([(16, 14), (4, 8), (6, 22), (14, 20)], fill=(252, 178, 38, 255), outline=(92, 48, 14, 255))
    d.polygon([(16, 14), (28, 8), (26, 22), (18, 20)], fill=(252, 178, 38, 255), outline=(92, 48, 14, 255))
    d.rectangle([14, 10, 18, 26], fill=(68, 36, 22, 255))
    d.ellipse([7, 12, 11, 16], fill=(95, 42, 128, 255))
    d.ellipse([21, 12, 25, 16], fill=(95, 42, 128, 255))
    save_trinket("amber_moth", img)


def main():
    make_gothic_surfaces()
    make_creatures_and_props()
    make_trinket_icons()
    print("Generated all gothic surfaces, creatures, CRT TV, trick-or-treater, and 18 trinket pixel textures!")


if __name__ == "__main__":
    main()
