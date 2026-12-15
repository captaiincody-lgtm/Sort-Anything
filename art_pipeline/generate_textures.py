#!/usr/bin/env python3
"""
Procedural Pixel-Art Texture Generator for Sort Anything! (Halloween Candy Edition)
Generates crisp, colorful nearest-neighbor pixel art textures (32x32 / 64x64)
for props, room surfaces and pets. Candy atlases are baked in candy_shop.py.
Run tests/candy_art.tscn -- --icons in Godot for the matching HUD icons.
"""

import os
import math
import random
from PIL import Image, ImageDraw

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(BASE_DIR, "assets", "textures")
PROP_TEX = os.path.join(TEX_DIR, "props")
PET_TEX = os.path.join(TEX_DIR, "pets")

for d in (PROP_TEX, PET_TEX):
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
    make_prop_textures()
    make_pet_textures()
    print("Generated prop and pet textures!")


if __name__ == "__main__":
    main()
