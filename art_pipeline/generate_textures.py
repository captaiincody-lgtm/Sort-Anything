#!/usr/bin/env python3
"""
Procedural Pixel-Art Texture Generator for Sort Anything! (Halloween Candy Edition)
Generates crisp, colorful nearest-neighbor pixel art textures (32x32 / 64x64)
for all 18 Halloween candies, Golden King-Size candy, props, room surfaces, pets, and HUD icons.
"""

import os
import math
import random
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(BASE_DIR, "assets", "textures")
CANDY_TEX = os.path.join(TEX_DIR, "candies")
ICON_TEX = os.path.join(TEX_DIR, "icons")
PROP_TEX = os.path.join(TEX_DIR, "props")
PET_TEX = os.path.join(TEX_DIR, "pets")

for d in (CANDY_TEX, ICON_TEX, PROP_TEX, PET_TEX):
    os.makedirs(d, exist_ok=True)


def px(img, x, y, color):
    w, h = img.size
    if 0 <= x < w and 0 <= y < h:
        img.putpixel((x, y), color)


def rect(img, x0, y0, x1, y1, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            px(img, x, y, color)


def dither_fill(img, c1, c2, step=2):
    w, h = img.size
    for y in range(h):
        for x in range(w):
            px(img, x, y, c1 if ((x // step + y // step) % 2 == 0) else c2)


def add_pixel_shading(img, strength=18):
    """Adds subtle crisp pixel edge highlight/shadow for tactile 3D pop."""
    w, h = img.size
    pix = img.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = pix[x, y]
            if a == 0:
                continue
            delta = 0
            if y < 2 or x < 2:
                delta = strength
            elif y >= h - 2 or x >= w - 2:
                delta = -strength
            pix[x, y] = (
                max(0, min(255, r + delta)),
                max(0, min(255, g + delta)),
                max(0, min(255, b + delta)),
                a,
            )


def draw_pixel_text_strip(img, y_start, pattern_rows, fg, bg=None):
    """Draws miniature crisp pixel glyphs centered horizontally."""
    w, _ = img.size
    pw = len(pattern_rows[0])
    ox = (w - pw) // 2
    for ry, row in enumerate(pattern_rows):
        for rx, ch in enumerate(row):
            if ch == "#":
                px(img, ox + rx, y_start + ry, fg)
            elif bg is not None and ch == ".":
                px(img, ox + rx, y_start + ry, bg)


def save_tex(img, path):
    img.save(path)


def make_snockers():
    img = Image.new("RGBA", (32, 32), (82, 42, 22, 255))
    # Chocolate brown wrapper base with subtle pixel texture
    dither_fill(img, (84, 42, 20, 255), (72, 35, 16, 255), 1)
    # Crimped gold/silver foil ends (left & right UV bands)
    for x in (0, 1, 2, 29, 30, 31):
        for y in range(32):
            c = (230, 195, 95, 255) if (y % 2 == 0) else (195, 150, 55, 255)
            px(img, x, y, c)
    # Bold white/red/blue classic fake candy bar stripe!
    rect(img, 4, 8, 28, 24, (245, 245, 250, 255))
    rect(img, 4, 7, 28, 9, (220, 40, 45, 255))
    rect(img, 4, 23, 28, 25, (220, 40, 45, 255))
    # "SNK" chunky blue pixel letters
    snk = [
        "###.#..#.#..#",
        "#...##.#.#.#.",
        "###.#.##.##..",
        "..#.#..#.#.#.",
        "###.#..#.#..#",
    ]
    draw_pixel_text_strip(img, 13, snk, (25, 75, 195, 255))
    add_pixel_shading(img, 14)
    return img


def make_pb_cup():
    img = Image.new("RGBA", (32, 32), (255, 122, 18, 255))
    # Bright pumpkin-orange wrapper base + fluted dark chocolate top band
    for y in range(32):
        for x in range(32):
            if y < 14:
                # Top dark chocolate fluted cup texture
                ridge = (x % 2 == 0)
                c = (95, 48, 24, 255) if ridge else (74, 34, 16, 255)
                px(img, x, y, c)
            elif y < 17:
                # Bright yellow trim stripe
                px(img, x, y, (255, 218, 45, 255))
            else:
                # Vivid orange wrapper with crinkled paper stripes
                c = (255, 118, 16, 255) if (x % 2 == 0) else (235, 96, 10, 255)
                px(img, x, y, c)
    # Cute brown "PB" pixel stamp
    pb = [
        "###..###.",
        "#..#.#..#",
        "###..###.",
        "#....#..#",
        "#....###.",
    ]
    draw_pixel_text_strip(img, 21, pb, (85, 38, 14, 255))
    return img


def make_gummy_worm():
    img = Image.new("RGBA", (32, 32), (80, 245, 65, 255))
    # Neon lime green -> electric yellow -> hot pink gummy gradient stripes with sugar sparkle!
    rng = random.Random(42)
    for y in range(32):
        for x in range(32):
            if x < 14:
                c = (72, 245, 70, 255)
            elif x < 18:
                c = (245, 235, 50, 255)
            else:
                c = (255, 45, 145, 255)
            # Sour sugar crystals!
            if rng.random() < 0.18:
                c = (min(255, c[0] + 65), min(255, c[1] + 65), min(255, c[2] + 65), 255)
            elif y % 4 == 0:
                c = (max(0, c[0] - 20), max(0, c[1] - 20), max(0, c[2] - 20), 255)
            px(img, x, y, c)
    return img


def make_lollipop():
    img = Image.new("RGBA", (32, 32), (255, 70, 175, 255))
    # Vibrant rainbow swirl disc (UV mapped radially / planar)
    colors = [
        (255, 55, 145, 255),
        (255, 225, 55, 255),
        (55, 225, 255, 255),
        (255, 255, 255, 255),
        (170, 80, 255, 255),
    ]
    cx, cy = 16, 16
    for y in range(32):
        for x in range(32):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            idx = int((ang / (2 * math.pi) * 5.0) + r * 0.42) % len(colors)
            px(img, x, y, colors[idx])
    # Glossy white pixel highlight dot
    rect(img, 10, 9, 13, 12, (255, 255, 255, 255))
    return img


def make_candy_corn():
    img = Image.new("RGBA", (32, 32), (255, 150, 20, 255))
    # Iconic 3 horizontal bands: White tip (top), Vibrant Orange middle, Sunny Yellow base
    for y in range(32):
        for x in range(32):
            if y < 10:
                c = (255, 252, 240, 255) if ((x + y) % 3 != 0) else (242, 238, 220, 255)
            elif y < 22:
                c = (255, 128, 12, 255) if ((x + y) % 3 != 0) else (242, 110, 8, 255)
            else:
                c = (255, 218, 25, 255) if ((x + y) % 3 != 0) else (245, 198, 15, 255)
            px(img, x, y, c)
    return img


def make_jawbreaker():
    img = Image.new("RGBA", (32, 32), (45, 225, 240, 255))
    dither_fill(img, (48, 228, 245, 255), (36, 208, 230, 255), 2)
    rng = random.Random(101)
    speckles = [
        (255, 50, 150, 255),
        (255, 225, 40, 255),
        (255, 110, 30, 255),
        (165, 65, 255, 255),
        (255, 255, 255, 255),
    ]
    for _ in range(55):
        sx = rng.randint(1, 30)
        sy = rng.randint(1, 30)
        c = rng.choice(speckles)
        px(img, sx, sy, c)
        if rng.random() < 0.45:
            px(img, sx + 1, sy, c)
            px(img, sx, sy + 1, c)
    return img


def make_fizz_rocket():
    img = Image.new("RGBA", (32, 32), (245, 240, 255, 255))
    # Stacked pastel tablets inside crinkled clear wrapper!
    bands = [
        (255, 145, 195, 255),
        (255, 240, 130, 255),
        (135, 235, 255, 255),
        (175, 255, 155, 255),
        (215, 165, 255, 255),
        (255, 195, 125, 255),
    ]
    for x in range(32):
        if x < 4 or x >= 28:
            for y in range(32):
                c = (235, 245, 255, 255) if (y % 2 == 0) else (200, 220, 245, 255)
                px(img, x, y, c)
        else:
            band_i = ((x - 4) // 4) % len(bands)
            col = bands[band_i]
            for y in range(32):
                # Crinkle shine strip along top
                if y in (6, 7, 22):
                    px(img, x, y, (255, 255, 255, 255))
                elif (x - 4) % 4 == 0:
                    px(img, x, y, (max(0, col[0] - 28), max(0, col[1] - 28), max(0, col[2] - 28), 255))
                else:
                    px(img, x, y, col)
    return img


def make_sour_belt():
    img = Image.new("RGBA", (32, 32), (255, 60, 80, 255))
    rainbow = [
        (255, 50, 75, 255),
        (255, 155, 25, 255),
        (255, 235, 45, 255),
        (65, 235, 95, 255),
        (45, 185, 255, 255),
        (175, 75, 255, 255),
    ]
    rng = random.Random(77)
    for y in range(32):
        col = rainbow[(y * len(rainbow)) // 32]
        for x in range(32):
            if rng.random() < 0.22:
                px(img, x, y, (255, 255, 255, 255))  # sour sugar crystals!
            else:
                px(img, x, y, col)
    return img


def make_eyeball_gum():
    img = Image.new("RGBA", (32, 32), (248, 248, 252, 255))
    # White eyeball with neon green iris, dark pupil, cute shine, and little red pixel squiggles
    cx, cy = 16, 16
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - cx, y - cy)
            if d < 3.6:
                px(img, x, y, (18, 18, 28, 255))
            elif d < 7.2:
                c = (55, 235, 75, 255) if ((x + y) % 2 == 0) else (35, 195, 55, 255)
                px(img, x, y, c)
            elif d < 8.2:
                px(img, x, y, (25, 110, 40, 255))
            else:
                px(img, x, y, (246, 246, 252, 255))
    # Catchlight sparkle
    rect(img, 14, 13, 16, 15, (255, 255, 255, 255))
    # Silly cartoon red veins around edges
    for vx, vy in [(4, 15), (5, 16), (6, 15), (7, 16), (26, 12), (25, 13), (24, 13), (15, 27), (16, 26), (16, 25)]:
        px(img, vx, vy, (235, 60, 75, 255))
    return img


def make_boo_mallow():
    img = Image.new("RGBA", (32, 32), (255, 252, 255, 255))
    dither_fill(img, (255, 250, 255, 255), (242, 238, 252, 255), 2)
    # Cute pixel kawaii ghost face!
    # Eyes
    rect(img, 10, 11, 13, 15, (32, 26, 48, 255))
    rect(img, 19, 11, 22, 15, (32, 26, 48, 255))
    px(img, 11, 12, (255, 255, 255, 255))
    px(img, 20, 12, (255, 255, 255, 255))
    # Rosy pastel pink cheeks
    rect(img, 7, 16, 10, 18, (255, 160, 195, 255))
    rect(img, 22, 16, 25, 18, (255, 160, 195, 255))
    # Cute tiny ':o' mouth
    rect(img, 15, 17, 17, 20, (48, 35, 65, 255))
    return img


def make_astro_crunch():
    img = Image.new("RGBA", (32, 32), (24, 92, 235, 255))
    dither_fill(img, (24, 95, 238, 255), (18, 76, 210, 255), 1)
    # Silver foil ends
    for x in (0, 1, 2, 29, 30, 31):
        for y in range(32):
            c = (230, 240, 255, 255) if (y % 2 == 0) else (175, 195, 220, 255)
            px(img, x, y, c)
    # Yellow/gold lightning bolt & stars!
    bolt = [
        "....###",
        "...###.",
        "..####.",
        ".######",
        "...###.",
        "..###..",
        ".##....",
    ]
    draw_pixel_text_strip(img, 12, bolt, (255, 225, 35, 255))
    for sx, sy in [(6, 7), (24, 8), (8, 24), (23, 23)]:
        px(img, sx, sy, (255, 250, 165, 255))
    add_pixel_shading(img, 14)
    return img


def make_taffy_squish():
    img = Image.new("RGBA", (32, 32), (255, 68, 122, 255))
    # Cherry pink & cream diagonal candy stripes!
    for y in range(32):
        for x in range(32):
            if x < 4 or x >= 28:
                c = (255, 235, 245, 255) if (y % 2 == 0) else (255, 145, 185, 255)
            else:
                band = ((x + y) // 4) % 2
                c = (255, 58, 112, 255) if band == 0 else (255, 185, 210, 255)
            px(img, x, y, c)
    add_pixel_shading(img, 12)
    return img


def make_caramel_apple():
    img = Image.new("RGBA", (32, 32), (215, 32, 42, 255))
    # Top bright candy-apple red, bottom thick golden caramel dip + festive pixel sprinkles!
    rng = random.Random(303)
    sprinkles = [(80, 245, 95, 255), (255, 235, 55, 255), (255, 100, 185, 255), (255, 255, 255, 255)]
    for y in range(32):
        drip = int(math.sin(y * 0.5) * 2)
        for x in range(32):
            wave = 14 + int(math.sin(x * 0.6) * 2.5)
            if y < wave:
                c = (225, 35, 48, 255) if ((x + y) % 4 != 0) else (245, 68, 72, 255)
            else:
                c = (212, 128, 32, 255) if ((x + y) % 3 != 0) else (188, 106, 20, 255)
                if y > wave + 2 and rng.random() < 0.14:
                    c = rng.choice(sprinkles)
            px(img, x, y, c)
    return img


def make_licorice_twist():
    img = Image.new("RGBA", (32, 32), (195, 18, 45, 255))
    # Glossy ruby red diagonal twist grooves
    for y in range(32):
        for x in range(32):
            stripe = (x + y * 2) % 6
            if stripe == 0:
                c = (255, 110, 130, 255)  # specular ridge
            elif stripe in (1, 2):
                c = (215, 22, 48, 255)
            elif stripe in (3, 4):
                c = (175, 12, 36, 255)
            else:
                c = (128, 8, 25, 255)  # groove shadow
            px(img, x, y, c)
    return img


def make_mint_disc():
    img = Image.new("RGBA", (32, 32), (245, 255, 250, 255))
    # Crisp mint-green & white starlight pinwheel!
    cx, cy = 16, 16
    for y in range(32):
        for x in range(32):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            spoke = int(((ang + math.pi) / (2 * math.pi) * 12.0) + r * 0.15) % 2
            if r < 2.2:
                c = (40, 220, 145, 255)
            elif spoke == 0:
                c = (48, 225, 145, 255)
            else:
                c = (245, 255, 250, 255)
            px(img, x, y, c)
    return img


def make_gold_coin():
    img = Image.new("RGBA", (32, 32), (248, 198, 38, 255))
    cx, cy = 16, 16
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - cx, y - cy)
            if d > 13.5:
                c = (205, 148, 18, 255)
            elif d > 11.5:
                c = (255, 232, 105, 255)
            else:
                c = (248, 196, 35, 255) if ((x + y) % 2 == 0) else (235, 178, 25, 255)
            px(img, x, y, c)
    # Embossed smiling pumpkin/star icon on coin!
    pump = [
        "....#....",
        "..#####..",
        ".#######.",
        ".##.#.##.",
        ".#######.",
        ".#.#.#.#.",
        "..#####..",
    ]
    draw_pixel_text_strip(img, 12, pump, (195, 128, 12, 255))
    return img


def make_sour_skull():
    img = Image.new("RGBA", (32, 32), (168, 52, 245, 255))
    dither_fill(img, (175, 58, 248, 255), (148, 38, 225, 255), 2)
    # Neon acid-green glowing skull eyes & grinning teeth!
    rect(img, 8, 9, 13, 14, (115, 255, 65, 255))
    rect(img, 19, 9, 24, 14, (115, 255, 65, 255))
    rect(img, 10, 11, 12, 13, (28, 16, 45, 255))
    rect(img, 20, 11, 22, 13, (28, 16, 45, 255))
    # Nose
    rect(img, 15, 15, 17, 18, (35, 18, 55, 255))
    # Teeth bar
    for tx in (10, 13, 16, 19):
        rect(img, tx, 21, tx + 2, 25, (145, 255, 95, 255))
    return img


def make_butter_drop():
    img = Image.new("RGBA", (32, 32), (255, 195, 28, 255))
    # Golden translucent butterscotch wrapper with warm amber sheen
    for y in range(32):
        for x in range(32):
            if x < 4 or x >= 28:
                c = (255, 238, 130, 255) if (y % 2 == 0) else (245, 185, 30, 255)
            else:
                d = math.hypot(x - 16, y - 16)
                if d < 5:
                    c = (255, 232, 85, 255)
                elif d < 10:
                    c = (250, 185, 20, 255)
                else:
                    c = (225, 145, 10, 255)
            px(img, x, y, c)
    # Diagonal cellophane highlight
    for i in range(6, 22):
        px(img, i, i - 2, (255, 252, 205, 255))
    return img


def make_golden_king():
    img = Image.new("RGBA", (32, 32), (255, 215, 45, 255))
    for y in range(32):
        for x in range(32):
            shimmer = (x + y) % 5
            if shimmer == 0:
                c = (255, 252, 185, 255)
            elif shimmer in (1, 2):
                c = (255, 212, 45, 255)
            else:
                c = (228, 168, 18, 255)
            px(img, x, y, c)
    crown = [
        "#...#...#",
        "##.###.##",
        "#########",
        "#########",
    ]
    draw_pixel_text_strip(img, 13, crown, (255, 255, 255, 255))
    return img


def make_candy_icon(candy_id, tex_img):
    """Creates a cute 64x64 crisp pixel-art HUD icon badge from each candy's texture."""
    base = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    draw = ImageDraw.Draw(base)
    # Draw distinct icon silhouette per candy type!
    if candy_id in ("snockers", "astro_crunch", "golden_king"):
        # Candy bar silhouette with crimped ends
        draw.polygon([(2, 10), (7, 13), (7, 19), (2, 22)], fill=(235, 210, 120, 255))
        draw.polygon([(30, 10), (25, 13), (25, 19), (30, 22)], fill=(235, 210, 120, 255))
        patch = tex_img.resize((18, 12), Image.NEAREST)
        base.paste(patch, (7, 10))
        draw.rectangle([7, 10, 24, 21], outline=(35, 20, 15, 255))
    elif candy_id in ("pb_cup",):
        draw.polygon([(7, 22), (25, 22), (27, 12), (5, 12)], fill=(255, 120, 18, 255), outline=(45, 20, 10, 255))
        draw.rectangle([7, 9, 25, 13], fill=(92, 46, 22, 255), outline=(45, 20, 10, 255))
    elif candy_id in ("gummy_worm",):
        pts = [(6, 24), (10, 16), (16, 20), (22, 10), (26, 8)]
        draw.line(pts[:3], fill=(72, 245, 70, 255), width=5)
        draw.line(pts[2:], fill=(255, 50, 150, 255), width=5)
    elif candy_id in ("lollipop",):
        draw.line([(16, 17), (16, 29)], fill=(245, 245, 250, 255), width=3)
        patch = tex_img.resize((18, 18), Image.NEAREST)
        mask = Image.new("L", (18, 18), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, 17, 17], fill=255)
        base.paste(patch, (7, 3), mask)
        draw.ellipse([7, 3, 24, 20], outline=(45, 20, 45, 255))
    elif candy_id in ("candy_corn",):
        draw.polygon([(16, 4), (6, 26), (26, 26)], fill=(255, 218, 25, 255))
        draw.polygon([(16, 4), (9, 20), (23, 20)], fill=(255, 128, 12, 255))
        draw.polygon([(16, 4), (12, 13), (20, 13)], fill=(255, 252, 240, 255))
        draw.polygon([(16, 4), (6, 26), (26, 26)], outline=(60, 30, 10, 255))
    elif candy_id in ("jawbreaker", "eyeball_gum", "mint_disc", "gold_coin"):
        patch = tex_img.resize((22, 22), Image.NEAREST)
        mask = Image.new("L", (22, 22), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, 21, 21], fill=255)
        base.paste(patch, (5, 5), mask)
        draw.ellipse([5, 5, 26, 26], outline=(40, 25, 45, 255))
    elif candy_id in ("fizz_rocket", "taffy_squish", "butter_drop"):
        draw.polygon([(2, 11), (8, 15), (8, 17), (2, 21)], fill=(245, 245, 255, 220))
        draw.polygon([(30, 11), (24, 15), (24, 17), (30, 21)], fill=(245, 245, 255, 220))
        patch = tex_img.resize((16, 14), Image.NEAREST)
        base.paste(patch, (8, 9))
        draw.rectangle([8, 9, 23, 22], outline=(45, 25, 45, 255))
    elif candy_id in ("sour_belt",):
        patch = tex_img.resize((24, 14), Image.NEAREST)
        base.paste(patch, (4, 9))
        draw.rectangle([4, 9, 27, 22], outline=(45, 20, 35, 255))
    elif candy_id in ("boo_mallow",):
        patch = tex_img.resize((20, 22), Image.NEAREST)
        mask = Image.new("L", (20, 22), 0)
        md = ImageDraw.Draw(mask)
        md.ellipse([0, 0, 19, 17], fill=255)
        md.rectangle([0, 9, 19, 21], fill=255)
        base.paste(patch, (6, 5), mask)
    elif candy_id in ("caramel_apple",):
        draw.line([(16, 2), (16, 9)], fill=(140, 88, 42, 255), width=3)
        patch = tex_img.resize((20, 20), Image.NEAREST)
        mask = Image.new("L", (20, 20), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, 19, 19], fill=255)
        base.paste(patch, (6, 8), mask)
        draw.ellipse([6, 8, 25, 27], outline=(60, 20, 15, 255))
    elif candy_id in ("licorice_twist",):
        patch = tex_img.resize((8, 24), Image.NEAREST)
        base.paste(patch, (12, 4))
        draw.rectangle([12, 4, 19, 27], outline=(60, 8, 18, 255))
    elif candy_id in ("sour_skull",):
        patch = tex_img.resize((20, 22), Image.NEAREST)
        mask = Image.new("L", (20, 22), 0)
        md = ImageDraw.Draw(mask)
        md.ellipse([0, 0, 19, 16], fill=255)
        md.rectangle([3, 12, 16, 21], fill=255)
        base.paste(patch, (6, 5), mask)
    else:
        base = tex_img.copy()

    return base.resize((64, 64), Image.NEAREST)


def make_prop_textures():
    # 1. 5 colorful Halloween Candy Bag patterns (pillowcase / trick-or-treat sacks!)
    bag_themes = [
        ("bag_pumpkin", (240, 118, 28, 255), (215, 92, 18, 255), (45, 28, 52, 255)),
        ("bag_witch", (118, 48, 175, 255), (92, 32, 145, 255), (95, 235, 95, 255)),
        ("bag_ghost", (245, 238, 225, 255), (225, 212, 198, 255), (255, 130, 35, 255)),
        ("bag_stripe", (235, 55, 115, 255), (255, 195, 45, 255), (255, 255, 255, 255)),
        ("bag_bat", (42, 48, 92, 255), (30, 34, 72, 255), (255, 215, 55, 255)),
    ]
    for name, c1, c2, acc in bag_themes:
        img = Image.new("RGBA", (64, 64), c1)
        for y in range(64):
            for x in range(64):
                if name == "bag_stripe":
                    c = c1 if ((x // 6) % 2 == 0) else c2
                else:
                    c = c1 if (((x // 2) + (y // 2)) % 2 == 0) else c2
                # Stitched cuff near top
                if y < 8:
                    c = acc if (x % 4 < 2) else c2
                px(img, x, y, c)
        # Cute repeating Halloween motifs on the bag!
        for oy in (18, 42):
            for ox in (12, 38):
                rect(img, ox, oy, ox + 10, oy + 8, acc)
                rect(img, ox + 2, oy + 2, ox + 4, oy + 4, c2)
                rect(img, ox + 6, oy + 2, ox + 8, oy + 4, c2)
                rect(img, ox + 2, oy + 6, ox + 8, oy + 7, c2)
        save_tex(img, os.path.join(PROP_TEX, f"{name}.png"))

    # 2. Jack-o'-lantern texture
    pump = Image.new("RGBA", (64, 64), (242, 115, 18, 255))
    for y in range(64):
        for x in range(64):
            rib = abs((x % 8) - 4)
            shade = -rib * 6
            px(pump, x, y, (max(0, min(255, 245 + shade)), max(0, min(255, 122 + shade)), max(0, min(255, 18 + shade)), 255))
    # Glowing carved face on front region
    glow = (255, 238, 110, 255)
    # Triangle eyes
    for i in range(6):
        rect(pump, 20 - i, 24 + i, 21 + i, 25 + i, glow)
        rect(pump, 42 - i, 24 + i, 43 + i, 25 + i, glow)
    # Jagged grin
    rect(pump, 16, 40, 48, 45, glow)
    rect(pump, 22, 40, 26, 43, (210, 88, 10, 255))
    rect(pump, 36, 40, 40, 43, (210, 88, 10, 255))
    rect(pump, 29, 43, 33, 45, (210, 88, 10, 255))
    save_tex(pump, os.path.join(PROP_TEX, "jack_o_lantern.png"))

    # 3. Cozy warm wood planks (tables, trays, doors, hallway floor)
    wood = Image.new("RGBA", (64, 64), (168, 108, 62, 255))
    rng = random.Random(55)
    for y in range(64):
        plank_tone = -10 if (y // 16) % 2 == 0 else 8
        for x in range(64):
            if y % 16 == 0:
                c = (95, 55, 28, 255)
            else:
                grain = int(math.sin(x * 0.25 + (y // 16) * 2.0) * 6) + rng.randint(-4, 4)
                c = (
                    max(0, min(255, 166 + plank_tone + grain)),
                    max(0, min(255, 106 + plank_tone + grain)),
                    max(0, min(255, 62 + plank_tone + grain)),
                    255,
                )
            px(wood, x, y, c)
    save_tex(wood, os.path.join(PROP_TEX, "wood_warm.png"))

    # 4. Candy-shop checkered cozy rug!
    rug = Image.new("RGBA", (64, 64), (245, 195, 125, 255))
    for y in range(64):
        for x in range(64):
            check = ((x // 8) + (y // 8)) % 2
            if check == 0:
                c = (128, 52, 152, 255) if ((x + y) % 2 == 0) else (114, 44, 138, 255)
            else:
                c = (242, 132, 42, 255) if ((x + y) % 2 == 0) else (228, 118, 32, 255)
            if x < 3 or x >= 61 or y < 3 or y >= 61:
                c = (255, 222, 112, 255)
            px(rug, x, y, c)
    save_tex(rug, os.path.join(PROP_TEX, "halloween_rug.png"))

    # 5. Cozy striped candy-shop wallpaper!
    wall = Image.new("RGBA", (64, 64), (72, 44, 96, 255))
    for y in range(64):
        for x in range(64):
            if (x // 8) % 2 == 0:
                c = (78, 48, 108, 255)
            else:
                c = (64, 38, 92, 255)
            if y < 6 or y >= 58:
                c = (235, 178, 92, 255)
            elif (x % 16 == 4) and (y % 16 == 8):
                c = (255, 205, 95, 255)  # cute little wallpaper stars!
            px(wall, x, y, c)
    save_tex(wall, os.path.join(PROP_TEX, "candy_wallpaper.png"))

    # 6. Hallway warm cream & teal striped wallpaper
    hwall = Image.new("RGBA", (64, 64), (242, 228, 198, 255))
    for y in range(64):
        for x in range(64):
            if y > 44:
                # Wooden wainscoting at bottom
                c = (142, 92, 54, 255) if (x % 8 != 0) else (110, 68, 36, 255)
            elif y in (43, 44):
                c = (212, 168, 96, 255)
            else:
                c = (245, 232, 204, 255) if ((x // 8) % 2 == 0) else (232, 214, 180, 255)
            px(hwall, x, y, c)
    save_tex(hwall, os.path.join(PROP_TEX, "hallway_wallpaper.png"))

    # 7. Hallway runner carpet (royal plum + gold trim)
    runner = Image.new("RGBA", (64, 64), (165, 42, 78, 255))
    for y in range(64):
        for x in range(64):
            if x < 5 or x >= 59:
                c = (245, 198, 72, 255)
            elif x in (6, 57):
                c = (255, 232, 145, 255)
            else:
                c = (178, 45, 82, 255) if (((x // 4) + (y // 4)) % 2 == 0) else (155, 36, 68, 255)
            px(runner, x, y, c)
    save_tex(runner, os.path.join(PROP_TEX, "hallway_runner.png"))

    # 8. Candy Shop Striped Awning (bright pink & white!)
    awning = Image.new("RGBA", (64, 64), (255, 95, 155, 255))
    for y in range(64):
        for x in range(64):
            c = (255, 82, 142, 255) if ((x // 8) % 2 == 0) else (255, 248, 235, 255)
            px(awning, x, y, c)
    save_tex(awning, os.path.join(PROP_TEX, "candy_awning.png"))

    # 9. Sorting Tray Mat texture (cozy cream doily / woven wood)
    tray = Image.new("RGBA", (64, 64), (218, 172, 118, 255))
    for y in range(64):
        for x in range(64):
            if x < 4 or x >= 60 or y < 4 or y >= 60:
                c = (132, 78, 42, 255)
            else:
                c = (232, 196, 148, 255) if ((x // 4 + y // 4) % 2 == 0) else (222, 182, 134, 255)
            px(tray, x, y, c)
    save_tex(tray, os.path.join(PROP_TEX, "sorting_tray.png"))

    # 10. Pumpkin Bucket (held in player's hand!)
    bucket = Image.new("RGBA", (64, 64), (255, 128, 22, 255))
    for y in range(64):
        for x in range(64):
            rib = abs((x % 8) - 4)
            c = (max(0, 255 - rib * 8), max(0, 132 - rib * 6), 20, 255)
            px(bucket, x, y, c)
    # Friendly black plastic jack-o'-lantern smile
    rect(bucket, 18, 22, 25, 29, (25, 20, 28, 255))
    rect(bucket, 39, 22, 46, 29, (25, 20, 28, 255))
    rect(bucket, 20, 38, 44, 44, (25, 20, 28, 255))
    rect(bucket, 26, 38, 30, 41, (255, 132, 22, 255))
    rect(bucket, 34, 41, 38, 44, (255, 132, 22, 255))
    save_tex(bucket, os.path.join(PROP_TEX, "pumpkin_bucket.png"))

    # 11. Hallway Door wood texture
    door = Image.new("RGBA", (64, 64), (155, 92, 52, 255))
    for y in range(64):
        for x in range(64):
            c = (158, 96, 54, 255) if ((x + y) % 3 != 0) else (146, 86, 46, 255)
            px(door, x, y, c)
    # Recessed decorative panels
    rect(door, 10, 8, 54, 28, (132, 76, 40, 255))
    rect(door, 12, 10, 52, 26, (168, 106, 62, 255))
    rect(door, 10, 34, 54, 56, (132, 76, 40, 255))
    rect(door, 12, 36, 52, 54, (168, 106, 62, 255))
    save_tex(door, os.path.join(PROP_TEX, "hallway_door.png"))

    # 12. Themed Halloween Candy Door panel texture (vibrant plum wood + candy pixel motifs!)
    cdoor = Image.new("RGBA", (64, 64), (82, 32, 118, 255))
    for y in range(64):
        for x in range(64):
            # Candy-striped outer border!
            if x < 5 or x >= 59 or y < 4 or y >= 60:
                band = ((x + y) // 4) % 2
                c = (255, 130, 22, 255) if band == 0 else (255, 228, 65, 255)
            else:
                c = (88, 36, 126, 255) if ((x + y) % 3 != 0) else (74, 28, 108, 255)
            px(cdoor, x, y, c)
    # Recessed bright plum-berry top & bottom candy panels
    rect(cdoor, 9, 8, 55, 29, (56, 18, 86, 255))
    rect(cdoor, 11, 10, 53, 27, (112, 46, 156, 255))
    rect(cdoor, 9, 34, 55, 56, (56, 18, 86, 255))
    rect(cdoor, 11, 36, 53, 54, (112, 46, 156, 255))
    # Colorful pixel-art wrapped candies & sprinkles painted right on the door panels!
    candy_spots = [
        (16, 15, (255, 68, 148, 255), (255, 232, 65, 255)),
        (30, 14, (58, 235, 110, 255), (255, 255, 255, 255)),
        (43, 16, (55, 215, 255, 255), (255, 125, 24, 255)),
        (17, 42, (255, 138, 20, 255), (255, 245, 225, 255)),
        (31, 44, (255, 55, 105, 255), (95, 245, 255, 255)),
        (44, 41, (255, 215, 38, 255), (255, 78, 175, 255)),
    ]
    for cx, cy, body_c, bow_c in candy_spots:
        rect(cdoor, cx - 2, cy + 1, cx, cy + 4, bow_c)
        rect(cdoor, cx + 6, cy + 1, cx + 8, cy + 4, bow_c)
        rect(cdoor, cx, cy, cx + 6, cy + 5, body_c)
        rect(cdoor, cx + 2, cy, cx + 4, cy + 5, bow_c)
    # Festive colorful pixel sprinkles across the door!
    sprinkle_cols = [(255, 230, 55, 255), (80, 250, 120, 255), (255, 85, 165, 255), (75, 225, 255, 255)]
    for idx, (sx, sy) in enumerate([(14, 23), (24, 22), (38, 23), (49, 22), (14, 50), (26, 49), (39, 51), (48, 49), (22, 31), (40, 31)]):
        rect(cdoor, sx, sy, sx + 2, sy + 2, sprinkle_cols[idx % len(sprinkle_cols)])
    save_tex(cdoor, os.path.join(PROP_TEX, "door_halloween_candy.png"))

    # 13. Candy-Shop Striped Arch Frame (Orange, Purple, Pink, Yellow!)
    cframe = Image.new("RGBA", (64, 64), (255, 128, 22, 255))
    stripe_cols = [
        (255, 125, 22, 255),
        (255, 235, 65, 255),
        (255, 68, 152, 255),
        (132, 48, 215, 255),
    ]
    for y in range(64):
        for x in range(64):
            idx = ((x + y) // 6) % len(stripe_cols)
            px(cframe, x, y, stripe_cols[idx])
    save_tex(cframe, os.path.join(PROP_TEX, "candy_frame_stripe.png"))


def make_pet_textures():
    # Barnaby the Zoomies Pup (Golden corgi/retriever pixel fur + happy face + red bandana)
    dog = Image.new("RGBA", (64, 64), (235, 165, 68, 255))
    dither_fill(dog, (238, 168, 72, 255), (222, 148, 55, 255), 2)
    # Cream belly/chest region
    rect(dog, 0, 40, 64, 64, (252, 238, 208, 255))
    # Cute red bandana stripe
    rect(dog, 0, 34, 64, 40, (225, 45, 58, 255))
    for x in range(2, 64, 6):
        px(dog, x, 36, (255, 255, 255, 255))
        px(dog, x + 1, 37, (255, 255, 255, 255))
    save_tex(dog, os.path.join(PET_TEX, "dog_fur.png"))

    dog_face = Image.new("RGBA", (32, 32), (238, 168, 72, 255))
    dither_fill(dog_face, (240, 170, 74, 255), (228, 156, 62, 255), 1)
    rect(dog_face, 8, 17, 24, 28, (252, 238, 208, 255))  # snout
    rect(dog_face, 8, 10, 12, 14, (28, 22, 22, 255))  # left eye
    rect(dog_face, 20, 10, 24, 14, (28, 22, 22, 255))  # right eye
    px(dog_face, 9, 11, (255, 255, 255, 255))
    px(dog_face, 21, 11, (255, 255, 255, 255))
    rect(dog_face, 14, 18, 18, 21, (38, 26, 26, 255))  # nose
    rect(dog_face, 14, 23, 18, 27, (255, 112, 142, 255))  # happy derpy tongue!
    save_tex(dog_face, os.path.join(PET_TEX, "dog_face.png"))

    # Mochi the Chaos Cat (Mischievous calico/tuxedo purple-black & cream with glowing emerald eyes!)
    cat = Image.new("RGBA", (64, 64), (48, 42, 62, 255))
    dither_fill(cat, (52, 46, 68, 255), (40, 34, 54, 255), 2)
    # Orange & cream calico patches!
    rect(cat, 6, 8, 24, 24, (245, 145, 52, 255))
    rect(cat, 38, 16, 58, 36, (252, 245, 235, 255))
    rect(cat, 0, 44, 64, 64, (252, 245, 235, 255))
    # Purple bell collar
    rect(cat, 0, 38, 64, 44, (175, 72, 235, 255))
    rect(cat, 28, 40, 36, 44, (255, 218, 48, 255))
    save_tex(cat, os.path.join(PET_TEX, "cat_fur.png"))

    cat_face = Image.new("RGBA", (32, 32), (50, 44, 64, 255))
    rect(cat_face, 0, 0, 15, 14, (245, 145, 52, 255))
    rect(cat_face, 7, 18, 25, 30, (252, 245, 235, 255))
    # Mischievous bright lime-gold eyes
    rect(cat_face, 7, 11, 13, 15, (145, 255, 72, 255))
    rect(cat_face, 19, 11, 25, 15, (145, 255, 72, 255))
    rect(cat_face, 10, 11, 12, 15, (20, 18, 28, 255))
    rect(cat_face, 20, 11, 22, 15, (20, 18, 28, 255))
    # Tiny pink triangle nose & ':3' mouth
    rect(cat_face, 15, 19, 17, 21, (255, 135, 175, 255))
    px(cat_face, 13, 23, (45, 35, 55, 255))
    px(cat_face, 14, 24, (45, 35, 55, 255))
    px(cat_face, 15, 23, (45, 35, 55, 255))
    px(cat_face, 16, 23, (45, 35, 55, 255))
    px(cat_face, 17, 24, (45, 35, 55, 255))
    px(cat_face, 18, 23, (45, 35, 55, 255))
    save_tex(cat_face, os.path.join(PET_TEX, "cat_face.png"))


def main():
    candy_builders = {
        "snockers": make_snockers,
        "pb_cup": make_pb_cup,
        "gummy_worm": make_gummy_worm,
        "lollipop": make_lollipop,
        "candy_corn": make_candy_corn,
        "jawbreaker": make_jawbreaker,
        "fizz_rocket": make_fizz_rocket,
        "sour_belt": make_sour_belt,
        "eyeball_gum": make_eyeball_gum,
        "boo_mallow": make_boo_mallow,
        "astro_crunch": make_astro_crunch,
        "taffy_squish": make_taffy_squish,
        "caramel_apple": make_caramel_apple,
        "licorice_twist": make_licorice_twist,
        "mint_disc": make_mint_disc,
        "gold_coin": make_gold_coin,
        "sour_skull": make_sour_skull,
        "butter_drop": make_butter_drop,
        "golden_king": make_golden_king,
    }

    for cid, fn in candy_builders.items():
        tex = fn()
        save_tex(tex, os.path.join(CANDY_TEX, f"{cid}.png"))
        icon = make_candy_icon(cid, tex)
        save_tex(icon, os.path.join(ICON_TEX, f"{cid}.png"))

    make_prop_textures()
    make_pet_textures()
    print(f"Generated {len(candy_builders)} candy textures + icons, prop textures, and pet textures!")


if __name__ == "__main__":
    main()
