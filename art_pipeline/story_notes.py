"""Close-up images for the memories Alice finds (shown in the memory viewer and the binder).
Run: python3 art_pipeline/story_notes.py   ->  assets/textures/story/*.png
Mom's handwriting uses alice_script.otf; printed text uses DejaVu. Drawn at 2x, then downsampled.
The family photo in divorce_folder.png is a painted placeholder; swap in a real image any time
(keep the file name, 680x880)."""
from pathlib import Path
from random import Random
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/textures/story'
OUT.mkdir(parents=True, exist_ok=True)
FONTS = ROOT / 'assets/fonts'
SCRIPT = str(FONTS / 'alice_script.otf')
DEJAVU = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
DEJAVU_B = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
DEJAVU_C = '/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'
SERIF_B = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
SERIF = '/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'
W, H = 680, 880
K = 2  # supersample


def font(path, size):
    return ImageFont.truetype(path, int(size * K))


def canvas(bg):
    return Image.new('RGBA', (W * K, H * K), bg)


def done(im, name):
    im = im.resize((W, H), Image.LANCZOS)
    im.save(OUT / (name + '.png'))
    print('wrote', name)


def noise_layer(size, rng, amount, scale=1):
    w, h = size
    small = Image.new('L', (max(1, w // scale), max(1, h // scale)))
    small.putdata([128 + int(rng.uniform(-amount, amount)) for _ in range(small.width * small.height)])
    return small.resize(size, Image.BICUBIC)


def paper(size, base, rng, grain=10):
    im = Image.new('RGBA', size, base)
    n = noise_layer(size, rng, grain, 3)
    tint = Image.merge('RGBA', [n, n, n, Image.new('L', size, 255)])
    return ImageChops.overlay(im, tint)


def hand(draw, xy, text, size, fill, rng, jitter=2.0, rot=0.0):
    """Cursive with a little wobble: each word gets its own baseline and tilt."""
    f = font(SCRIPT, size)
    x, y = xy
    for word in text.split(' '):
        w = draw.textlength(word + ' ', font=f)
        dy = rng.uniform(-jitter, jitter) * K
        draw.text((x, y + dy), word, font=f, fill=fill)
        x += w
    return x


# ── 1. Helen's prescription ───────────────────────────────────────────────
def prescription():
    rng = Random(4)
    im = canvas((24, 18, 30, 255))
    d = ImageDraw.Draw(im)
    # mirrored-cabinet shelf glow behind the bottle
    glow = Image.new('L', im.size, 0)
    ImageDraw.Draw(glow).ellipse((120 * K, 140 * K, 560 * K, 760 * K), fill=110)
    glow = glow.filter(ImageFilter.GaussianBlur(90 * K))
    im = Image.composite(Image.new('RGBA', im.size, (92, 70, 86, 255)), im, glow)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 760 * K, W * K, H * K), fill=(54, 44, 58, 255))
    d.line((0, 760 * K, W * K, 760 * K), fill=(150, 132, 150, 255), width=3 * K)
    # bottle body (translucent amber) with a soft vertical highlight
    bx0, bx1, by0, by1 = 178, 502, 250, 758
    body = Image.new('RGBA', im.size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.rounded_rectangle((bx0 * K, by0 * K, bx1 * K, by1 * K), radius=34 * K, fill=(214, 112, 22, 236))
    im = Image.alpha_composite(im, body)
    shine = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(shine).rounded_rectangle(((bx0 + 30) * K, (by0 + 40) * K, (bx0 + 62) * K, (by1 - 40) * K), radius=14 * K, fill=(255, 226, 170, 90))
    ImageDraw.Draw(shine).rounded_rectangle(((bx1 - 44) * K, (by0 + 40) * K, (bx1 - 30) * K, (by1 - 40) * K), radius=7 * K, fill=(110, 46, 6, 70))
    im = Image.alpha_composite(im, shine.filter(ImageFilter.GaussianBlur(6 * K)))
    d = ImageDraw.Draw(im)
    # pills inside, seen through the amber
    for i in range(16):
        px, py = rng.uniform(bx0 + 30, bx1 - 50), rng.uniform(560, 735)
        d.ellipse(((px - 16) * K, (py - 9) * K, (px + 16) * K, (py + 9) * K), fill=(236, 196, 140, 255), outline=(170, 90, 30, 255), width=K)
    # child-proof cap
    d.rounded_rectangle(((bx0 - 14) * K, (by0 - 96) * K, (bx1 + 14) * K, (by0 + 6) * K), radius=18 * K, fill=(246, 244, 238, 255))
    for i in range(26):
        x = bx0 - 4 + i * 13
        d.line((x * K, (by0 - 86) * K, x * K, (by0 - 6) * K), fill=(214, 210, 202, 255), width=3 * K)
    d.text(((W / 2) * K, (by0 - 46) * K), 'PUSH DOWN & TURN', font=font(DEJAVU_C, 17), fill=(150, 146, 140, 255), anchor='mm')
    # the label, torn after the first name
    lx0, lx1, ly0, ly1 = bx0 + 8, bx1 - 8, 300, 552
    lab = paper(((lx1 - lx0) * K, (ly1 - ly0) * K), (250, 248, 240, 255), rng, 6)
    ld = ImageDraw.Draw(lab)
    lw = lab.width
    ld.rectangle((0, 0, lw, 34 * K), fill=(36, 74, 140, 255))
    ld.text((14 * K, 17 * K), 'CORNER STREET PHARMACY', font=font(DEJAVU_C, 17), fill=(255, 255, 255, 255), anchor='lm')
    ld.text((14 * K, 52 * K), 'Rx 0417712      DR. A. PRUITT', font=font(DEJAVU, 13), fill=(40, 40, 48, 255), anchor='lm')
    ld.text((14 * K, 84 * K), 'HELEN', font=font(DEJAVU_B, 26), fill=(24, 24, 30, 255), anchor='lm')
    ld.text((14 * K, 122 * K), 'SERTRALINE 50 MG TABLETS', font=font(DEJAVU_C, 18), fill=(24, 24, 30, 255), anchor='lm')
    ld.text((14 * K, 152 * K), 'TAKE ONE TABLET BY MOUTH', font=font(DEJAVU, 14), fill=(40, 40, 48, 255), anchor='lm')
    ld.text((14 * K, 172 * K), 'ONCE DAILY.', font=font(DEJAVU, 14), fill=(40, 40, 48, 255), anchor='lm')
    ld.text((14 * K, 210 * K), 'QTY: 30', font=font(DEJAVU_B, 14), fill=(40, 40, 48, 255), anchor='lm')
    ld.text((150 * K, 210 * K), 'REFILLS: 0', font=font(DEJAVU_B, 14), fill=(176, 28, 40, 255), anchor='lm')
    # torn-away strip: a ragged edge after HELEN
    mask = Image.new('L', lab.size, 255)
    md = ImageDraw.Draw(mask)
    pts = [(lw, 64 * K)]
    x = lw
    y = 64 * K
    while x > 118 * K:
        x -= rng.uniform(6, 16) * K
        y = 64 * K + rng.uniform(-6, 6) * K
        pts.append((x, y))
    pts += [(118 * K, 104 * K)]
    x = 118 * K
    while x < lw:
        x += rng.uniform(6, 16) * K
        pts.append((x, 104 * K + rng.uniform(-6, 6) * K))
    pts += [(lw, 104 * K)]
    md.polygon(pts, fill=0)
    lab.putalpha(mask)
    im.alpha_composite(lab, (lx0 * K, ly0 * K))
    # warning sticker on the side
    d = ImageDraw.Draw(im)
    d.rounded_rectangle(((bx1 - 4) * K, 590 * K, (bx1 + 46) * K, 700 * K), radius=6 * K, fill=(252, 214, 64, 255))
    d.text(((bx1 + 21) * K, 645 * K), 'MAY\nCAUSE\nDROW-\nSINESS', font=font(DEJAVU_C, 10), fill=(40, 30, 10, 255), anchor='mm', align='center')
    done(im, 'helens_prescription')


# ── 2. The soaked note with Helen's number ────────────────────────────────
def wet_number():
    rng = Random(9)
    base = paper((W * K, H * K), (232, 226, 196, 255), rng, 14)
    d = ImageDraw.Draw(base)
    for i in range(22):
        y = (120 + i * 34) * K
        d.line((0, y, W * K, y), fill=(120, 150, 190, 200), width=2 * K)
    d.line((96 * K, 0, 96 * K, H * K), fill=(214, 110, 120, 200), width=2 * K)
    # the number, then run downward as if soaked
    ink = Image.new('RGBA', base.size, (0, 0, 0, 0))
    idr = ImageDraw.Draw(ink)
    hand(idr, (112 * K, 318 * K), '573-042-2576', 68, (30, 40, 110, 255), rng, 4)
    hand(idr, (150 * K, 452 * K), 'call me', 54, (30, 40, 110, 210), rng, 3)
    runs = ink.copy()
    for k in range(1, 9):
        shifted = ImageChops.offset(ink, 0, k * 7 * K)
        a = shifted.getchannel('A').point(lambda v, k=k: int(v * (0.5 - k * 0.05)))
        shifted.putalpha(a)
        runs = Image.alpha_composite(shifted, runs)
    runs = runs.filter(ImageFilter.GaussianBlur(2.2 * K))
    base = Image.alpha_composite(base, runs)
    base = Image.alpha_composite(base, ink.filter(ImageFilter.GaussianBlur(0.9 * K)))
    # water stains
    stain = Image.new('L', base.size, 0)
    sd = ImageDraw.Draw(stain)
    for i in range(9):
        cx, cy, r = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(60, 210)
        sd.ellipse(((cx - r) * K, (cy - r * .8) * K, (cx + r) * K, (cy + r * .8) * K), fill=int(rng.uniform(40, 90)))
    stain = stain.filter(ImageFilter.GaussianBlur(26 * K))
    base = Image.composite(Image.new('RGBA', base.size, (150, 170, 150, 255)), base, stain)
    rim = stain.filter(ImageFilter.FIND_EDGES).point(lambda v: min(255, v * 6)).filter(ImageFilter.GaussianBlur(3 * K))
    base = Image.composite(Image.new('RGBA', base.size, (120, 120, 90, 255)), base, rim)
    # torn, wavy edges on a murky background
    bg = Image.new('RGBA', base.size, (22, 40, 34, 255))
    mask = Image.new('L', base.size, 0)
    md = ImageDraw.Draw(mask)
    pts = []
    x0, y0, x1, y1 = 52, 60, W - 46, H - 70
    for i in range(40):
        pts.append(((x0 + (x1 - x0) * i / 39) * K, (y0 + rng.uniform(-4, 4)) * K))
    for i in range(50):
        pts.append(((x1 + rng.uniform(-3, 3)) * K, (y0 + (y1 - y0) * i / 49) * K))
    for i in range(40):  # the bottom tore off unevenly
        pts.append(((x1 - (x1 - x0) * i / 39) * K, (y1 - 30 + 30 * sin(i * .7) + rng.uniform(-10, 10)) * K))
    for i in range(50):
        pts.append(((x0 + rng.uniform(-3, 3)) * K, (y1 - (y1 - y0) * i / 49) * K))
    md.polygon(pts, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.5 * K))
    im = Image.composite(base, bg, mask)
    done(im, 'wet_phone_number')


# ── 3. Alice's Adventures in Wonderland ───────────────────────────────────
def wonderland():
    rng = Random(5)
    im = canvas((32, 20, 26, 255))
    cover = paper((520 * K, 740 * K), (150, 32, 44, 255), rng, 18)
    cd = ImageDraw.Draw(cover)
    gold = (226, 180, 92, 255)
    cw, ch = cover.size
    for inset, wdt in [(22, 4), (36, 2)]:
        cd.rounded_rectangle((inset * K, inset * K, cw - inset * K, ch - inset * K), radius=10 * K, outline=gold, width=wdt * K)
    cd.text((cw / 2, 150 * K), "Alice's", font=font(SERIF_B, 54), fill=gold, anchor='mm')
    cd.text((cw / 2, 220 * K), 'Adventures', font=font(SERIF_B, 46), fill=gold, anchor='mm')
    cd.text((cw / 2, 270 * K), 'in', font=font(SERIF, 30), fill=gold, anchor='mm')
    cd.text((cw / 2, 330 * K), 'Wonderland', font=font(SERIF_B, 54), fill=gold, anchor='mm')
    # a simple gilt oval with a pocket watch
    cd.ellipse((180 * K, 400 * K, 340 * K, 580 * K), outline=gold, width=3 * K)
    cd.ellipse((214 * K, 446 * K, 306 * K, 538 * K), outline=gold, width=4 * K)
    cd.rectangle((252 * K, 428 * K, 268 * K, 446 * K), fill=gold)
    cd.line((260 * K, 492 * K, 260 * K, 462 * K), fill=gold, width=3 * K)
    cd.line((260 * K, 492 * K, 282 * K, 500 * K), fill=gold, width=3 * K)
    cd.text((cw / 2, 660 * K), 'LEWIS CARROLL', font=font(SERIF, 24), fill=gold, anchor='mm')
    # worn corners and a faded patch where hands held it
    wear = Image.new('L', cover.size, 0)
    wd = ImageDraw.Draw(wear)
    for cx, cy in [(0, 0), (cw, 0), (0, ch), (cw, ch)]:
        wd.ellipse((cx - 70 * K, cy - 70 * K, cx + 70 * K, cy + 70 * K), fill=140)
    wd.ellipse((cw * .62, ch * .55, cw * 1.1, ch * .95), fill=60)
    wear = wear.filter(ImageFilter.GaussianBlur(30 * K))
    cover = Image.composite(Image.new('RGBA', cover.size, (196, 120, 104, 255)), cover, wear)
    im.alpha_composite(cover, (80 * K, 90 * K))
    # spine shadow and page edges
    d = ImageDraw.Draw(im)
    d.rectangle((80 * K, 90 * K, 100 * K, 830 * K), fill=(90, 16, 26, 255))
    d.rectangle((600 * K, 100 * K, 612 * K, 822 * K), fill=(236, 222, 188, 255))
    for i in range(6):
        d.line(((602 + i * 2) * K, 100 * K, (602 + i * 2) * K, 822 * K), fill=(210, 194, 160, 255), width=1)
    # the folded paper bookmark poking out of the top
    d.polygon([(420 * K, 44 * K), (476 * K, 40 * K), (480 * K, 96 * K), (424 * K, 98 * K)], fill=(246, 238, 214, 255))
    d.line((448 * K, 42 * K, 452 * K, 97 * K), fill=(200, 190, 166, 255), width=2 * K)
    done(im, 'wonderland_book')


# ── 4. The bookmark: Mom's party list ─────────────────────────────────────
def bookmark():
    rng = Random(11)
    im = canvas((40, 28, 22, 255))
    pp = paper((560 * K, 760 * K), (246, 238, 214, 255), rng, 10)
    pd = ImageDraw.Draw(pp)
    pw, ph = pp.size
    # fold creases (it was folded in four to fit the book)
    for x, y0, y1 in [(pw / 2, 0, ph)]:
        pd.line((x, y0, x, y1), fill=(214, 202, 172, 255), width=3 * K)
    pd.line((0, ph / 2, pw, ph / 2), fill=(214, 202, 172, 255), width=3 * K)
    ink = (52, 36, 70, 255)
    hand(pd, (46 * K, 60 * K), "Alice's Birthday Party!", 54, ink, rng, 3)
    y = 170
    for line in ['chocolate cake (NOT vanilla)', 'pink balloons', 'candles + the good plates', 'invite the Marsh girls']:
        pd.ellipse((56 * K, (y + 22) * K, 66 * K, (y + 32) * K), fill=ink)
        hand(pd, (84 * K, y * K), line, 40, ink, rng, 2.5)
        y += 64
    hand(pd, (46 * K, 470 * K), 'appt. 10:30 am', 44, ink, rng, 2)
    hand(pd, (96 * K, 526 * K), "(don't cancel again)", 36, (98, 64, 90, 255), rng, 2)
    # the date, underlined twice
    end = hand(pd, (190 * K, 610 * K), '05/04', 76, (150, 28, 48, 255), rng, 1)
    for k, dy in enumerate([104, 120]):
        pts = []
        for i in range(24):
            t = i / 23
            pts.append(((176 + t * ((end / K) - 160)) * K, (610 + dy + sin(t * 9 + k) * 2.5 + k * 1.5) * K))
        pd.line(pts, fill=(150, 28, 48, 255), width=4 * K, joint='curve')
    rot = pp.rotate(-3, resample=Image.BICUBIC, expand=True)
    im.alpha_composite(rot, ((W * K - rot.width) // 2, (H * K - rot.height) // 2))
    done(im, 'birthday_bookmark')


# ── 5. The divorce folder and the family photo ────────────────────────────
def family_photo(size):
    """Painted placeholder: a sunny backyard, Dad, Mom and little Alice. Replace with real art."""
    rng = Random(21)
    w, h = size
    ph = Image.new('RGBA', size, (250, 246, 236, 255))
    pic = Image.new('RGBA', (w - 40 * K, int(h * .78)), (0, 0, 0, 255))
    pdr = ImageDraw.Draw(pic)
    pw, phh = pic.size
    for i in range(phh):
        t = i / phh
        c = (int(150 + 90 * t), int(196 + 30 * t), int(230 - 40 * t), 255) if t < .55 else (int(110 - 30 * t), int(160 - 40 * t), int(80 - 20 * t), 255)
        pdr.line((0, i, pw, i), fill=c)
    pdr.rectangle((int(pw * .62), int(phh * .18), pw, int(phh * .58)), fill=(214, 196, 170, 255))  # the house
    pdr.polygon([(int(pw * .58), int(phh * .2)), (int(pw * .81), int(phh * .02)), (pw + 10, int(phh * .2))], fill=(120, 60, 60, 255))
    pdr.rectangle((int(pw * .7), int(phh * .3), int(pw * .78), int(phh * .42)), fill=(120, 150, 180, 255))

    def person(cx, foot, height, shirt, hair, legs=(60, 64, 90, 255), skin=(240, 200, 170, 255), long_hair=False):
        head = height * .15
        neck = foot - height * .8
        hd = (cx - head * .55, neck - head * 1.1, cx + head * .55, neck)
        if long_hair:
            pdr.rounded_rectangle((cx - head * .72, neck - head * 1.18, cx + head * .72, neck + head * .9), radius=int(head * .5), fill=hair)
        pdr.rounded_rectangle((cx - height * .15, neck, cx + height * .15, foot - height * .36), radius=int(height * .07), fill=shirt)
        pdr.rounded_rectangle((cx - height * .12, foot - height * .4, cx - height * .015, foot), radius=int(height * .02), fill=legs)
        pdr.rounded_rectangle((cx + height * .015, foot - height * .4, cx + height * .12, foot), radius=int(height * .02), fill=legs)
        pdr.ellipse(hd, fill=skin)
        pdr.chord((hd[0] - head * .06, hd[1] - head * .08, hd[2] + head * .06, hd[3] - head * .35), 180, 360, fill=hair)
        for s_ in (-1, 1):
            pdr.ellipse((cx + s_ * head * .2 - head * .05, neck - head * .62, cx + s_ * head * .2 + head * .05, neck - head * .52), fill=(50, 40, 40, 255))
        pdr.arc((cx - head * .2, neck - head * .5, cx + head * .2, neck - head * .25), 20, 160, fill=(150, 70, 70, 255), width=max(1, int(head * .05)))
    foot = int(phh * .93)
    person(pw * .27, foot, phh * .7, (70, 110, 160, 255), (70, 48, 34, 255))
    person(pw * .62, foot, phh * .64, (214, 112, 140, 255), (52, 30, 34, 255), legs=(90, 70, 110, 255), long_hair=True)
    person(pw * .45, foot, phh * .38, (40, 34, 50, 255), (40, 26, 34, 255), legs=(40, 34, 50, 255), long_hair=True)
    # Dad's and Mom's arms around her
    pdr.line((pw * .33, foot - phh * .44, pw * .41, foot - phh * .27), fill=(70, 110, 160, 255), width=int(phh * .045))
    pdr.line((pw * .56, foot - phh * .4, pw * .49, foot - phh * .27), fill=(214, 112, 140, 255), width=int(phh * .045))
    pic = pic.filter(ImageFilter.GaussianBlur(1.6 * K))
    warm = Image.new('RGBA', pic.size, (255, 200, 140, 60))
    pic = Image.alpha_composite(pic, warm)
    ph.alpha_composite(pic, (20 * K, 20 * K))
    ImageDraw.Draw(ph).text((w / 2, h - 46 * K), 'the three of us', font=font(SCRIPT, 34), fill=(70, 60, 80, 255), anchor='mm')
    return ph


def divorce_folder():
    rng = Random(31)
    im = canvas((34, 30, 28, 255))
    folder = paper((600 * K, 760 * K), (214, 180, 116, 255), rng, 16)
    fd = ImageDraw.Draw(folder)
    fw, fh = folder.size
    fd.rectangle((0, 0, 220 * K, 40 * K), fill=(200, 166, 104, 255))
    # the court papers peeking out
    sheet = paper((520 * K, 640 * K), (246, 244, 236, 255), rng, 5)
    sd = ImageDraw.Draw(sheet)
    sd.text((260 * K, 50 * K), 'IN THE CIRCUIT COURT', font=font(SERIF_B, 20), fill=(30, 30, 36, 255), anchor='mm')
    sd.text((260 * K, 84 * K), 'IN RE THE MARRIAGE OF', font=font(SERIF, 16), fill=(30, 30, 36, 255), anchor='mm')
    sd.text((260 * K, 128 * K), 'PETITION FOR DISSOLUTION', font=font(SERIF_B, 22), fill=(30, 30, 36, 255), anchor='mm')
    sd.text((260 * K, 158 * K), 'OF MARRIAGE', font=font(SERIF_B, 22), fill=(30, 30, 36, 255), anchor='mm')
    for i in range(14):
        y = (206 + i * 26) * K
        sd.line((40 * K, y, (480 - rng.uniform(0, 140)) * K, y), fill=(120, 120, 130, 255), width=3 * K)
    sd.text((300 * K, 590 * K), 'Respondent', font=font(SERIF, 14), fill=(60, 60, 70, 255), anchor='mm')
    sd.line((200 * K, 570 * K, 420 * K, 570 * K), fill=(60, 60, 70, 255), width=2)
    hand(sd, (226 * K, 530 * K), 'Helen', 40, (40, 40, 110, 255), rng, 1)
    folder.alpha_composite(sheet.rotate(2, resample=Image.BICUBIC, expand=True), (30 * K, 70 * K))
    photo = family_photo((300 * K, 360 * K)).rotate(-7, resample=Image.BICUBIC, expand=True)
    folder.alpha_composite(photo, (250 * K, 330 * K))
    fd = ImageDraw.Draw(folder)
    fd.rounded_rectangle((388 * K, 318 * K, 404 * K, 384 * K), radius=6 * K, outline=(170, 176, 186, 255), width=4 * K)  # paper clip
    # oil and dirt
    stain = Image.new('L', folder.size, 0)
    std = ImageDraw.Draw(stain)
    for cx, cy, r in [(60, 690, 110), (540, 80, 70), (470, 700, 50), (90, 210, 40)]:
        std.ellipse(((cx - r) * K, (cy - r * .7) * K, (cx + r) * K, (cy + r * .7) * K), fill=150)
    for i in range(5):  # greasy smears
        x, y = rng.uniform(20, 560) * K, rng.uniform(20, 720) * K
        std.line((x, y, x + rng.uniform(60, 160) * K, y + rng.uniform(-30, 30) * K), fill=110, width=int(rng.uniform(10, 22) * K))
    stain = stain.filter(ImageFilter.GaussianBlur(14 * K))
    folder = Image.composite(Image.new('RGBA', folder.size, (58, 40, 20, 255)), folder, stain.point(lambda v: int(v * .7)))
    im.alpha_composite(folder.rotate(-2, resample=Image.BICUBIC, expand=True), (30 * K, 40 * K))
    done(im, 'divorce_folder')
    fp = family_photo((560 * K, 680 * K))
    full = canvas((34, 30, 28, 255))
    full.alpha_composite(fp.rotate(-3, resample=Image.BICUBIC, expand=True), (40 * K, 80 * K))
    done(full, 'family_photo')


# ── 6. Dad's garage calendar ──────────────────────────────────────────────
def calendar():
    rng = Random(41)
    im = canvas((242, 238, 226, 255))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W * K, 250 * K), fill=(70, 96, 120, 255))
    d.text((W / 2 * K, 120 * K), 'HARLAN AUTO PARTS', font=font(DEJAVU_C, 30), fill=(240, 236, 220, 255), anchor='mm')
    d.text((W / 2 * K, 180 * K), 'Thanks for your business!', font=font(DEJAVU, 18), fill=(210, 220, 230, 255), anchor='mm')
    d.text((W / 2 * K, 300 * K), 'MARCH', font=font(DEJAVU_B, 40), fill=(40, 40, 48, 255), anchor='mm')
    x0, y0, cw, ch = 40, 350, 86, 92
    for i, day in enumerate('SMTWTFS'):
        d.text(((x0 + cw * i + cw / 2) * K, (y0 - 14) * K), day, font=font(DEJAVU_B, 18), fill=(90, 90, 100, 255), anchor='mm')
    n = 1
    for row in range(5):
        for col in range(7):
            if row == 0 and col < 3:
                continue
            if n > 31:
                break
            cx, cy = x0 + col * cw, y0 + row * ch
            d.rectangle((cx * K, cy * K, (cx + cw) * K, (cy + ch) * K), outline=(180, 176, 168, 255), width=2 * K)
            d.text(((cx + 8) * K, (cy + 6) * K), str(n), font=font(DEJAVU, 16), fill=(60, 60, 70, 255))
            if col == 6:
                hand(d, ((cx + 4) * K, (cy + 30) * K), 'CLEAN', 22, (30, 40, 110, 255), rng, 1)
                hand(d, ((cx + 4) * K, (cy + 54) * K), 'GARAGE', 22, (30, 40, 110, 255), rng, 1)
                d.line(((cx + 4) * K, (cy + 72) * K, (cx + cw - 6) * K, (cy + 34) * K), fill=(170, 30, 40, 255), width=4 * K)
            n += 1
    done(im, 'garage_calendar')


if __name__ == '__main__':
    prescription()
    wet_number()
    wonderland()
    bookmark()
    divorce_folder()
    calendar()
