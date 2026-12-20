"""The Arcade Prize Vault (door 5). Vertex-painted prizes and props in the Tide/Hallows kit style.
Run with Blender's Python module:  python3 art_pipeline/arcade.py [prizes|props|<function names>]
Godot coordinates: +Y up, +Z faces the viewer. Pieces sit on y=0 unless noted.
Faces drawn inside `with m.lit():` go to a separate <name>_glow.glb that Godot renders as neon.
"""
import sys
from contextlib import contextmanager
from math import pi, tau, sin, cos, sqrt, atan2
from pathlib import Path
from random import Random
sys.path.insert(0, str(Path(__file__).parent))
import bpy
import hallows as kit
from hallows import Shop, ROOT, tint

OUT = ROOT / 'assets/models/arcade'
(OUT / 'prizes').mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(1980)
rnd, pick = rng.uniform, rng.choice
S = (-1, 1)

# ── palette ─────────────────────────────────────────────────────────────
ink = '1b1430'
night = '241b44'
grape = '3a2466'
white = 'fffaf0'
cream = 'fff1d6'
black = '15121c'
chrome = 'd7dde8'
steel = '8f97a8'
gunmetal = '4b5163'
gold = 'ffcc3d'
brass = 'd59b2c'
red = 'ff3b5c'
cherry = 'd8203f'
pink = 'ff6fb1'
blush = 'ffb3d1'
orange = 'ff9a3c'
lemon = 'ffe45c'
lime = '9be84a'
green = '3fbf5f'
mint = '8ff0c8'
cyan = '3fd8ff'
sky = '8fd3ff'
blue = '3d6bff'
navy = '23307a'
violet = 'b07cff'
purple = '7a3fd8'
brown = 'a4683a'
tan = 'e2b483'
cocoa = '6a3a22'
skin = 'ffd9c4'

# category tag colours (match PrizeCatalog.gd)
CAT = {'plush': 'ff5fa2', 'toys': '3fd8ff', 'sweets': 'ff9a3c', 'gags': '9be84a', 'bling': 'b07cff', 'retro': 'ffd23c'}


class Arcade(Shop):
    def __init__(self):
        super().__init__()
        self._glow = None

    @contextmanager
    def lit(self):
        """Faces drawn inside go to the neon mesh."""
        if self._glow is None:
            self._glow = Arcade()
        saved = self.verts, self.faces, self.colors
        self.verts, self.faces, self.colors = self._glow.verts, self._glow.faces, self._glow.colors
        try:
            yield
        finally:
            self._glow.verts, self._glow.faces, self._glow.colors = self.verts, self.faces, self.colors
            self.verts, self.faces, self.colors = saved

    def ship(self, name, folder=OUT):
        if self.faces:
            _export(self, name, folder)
        if self._glow is not None and self._glow.faces:
            _export(self._glow, name + '_glow', folder)

    # ── helpers ───────────────────────────────────────────────────────
    def ball(self, x, y, z, w, h, d, c, n=8, mm=4, p=.95):
        self.soft(x, y, z, w, h, d, c, p, n, mm)

    def dot(self, x, y, z, r, c):
        self.soft(x, y, z, r * 2, r * 2, r * 2, c, 1, 6 if r > .012 else 4, 3 if r > .012 else 2)

    def eyes(self, x, y, z, gap, r, c=black):
        for s in S:
            self.dot(x + s * gap, y, z, r, c)
            self.dot(x + s * gap + r * .3, y + r * .35, z + r * .7, r * .32, white)

    def cyl(self, x, y, z, r, h, c, n=12):
        self.disc(x, y + h / 2, z, r, h, c, n)

    def tag(self, x, y, z, cat, s=1.):
        """The little category ticket every prize wears."""
        c = CAT[cat]
        self.box(x, y, z, .05 * s, .032 * s, .005 * s, c)
        self.box(x - .012 * s, y, z + .003 * s, .006 * s, .028 * s, .002 * s, white)
        self.tube((x - .02 * s, y + .014 * s, z), (x - .03 * s, y + .03 * s, z - .005), .0025 * s, white, 4)

    def ring_xy(self, x, y, z, r, t, c, n=16, k=5):
        """A torus standing in the XY plane (faces the viewer)."""
        for i in range(n):
            a0, a1 = i * tau / n, (i + 1) * tau / n
            for j in range(k):
                b0, b1 = j * tau / k, (j + 1) * tau / k
                def p(a, b):
                    rr = r + t * cos(b)
                    return (x + rr * cos(a), y + rr * sin(a), z + t * sin(b))
                self.face([p(a0, b0), p(a1, b0), p(a1, b1), p(a0, b1)], c)

    def ring_xz(self, x, y, z, r, t, c, n=16, k=5):
        """A torus lying flat."""
        for i in range(n):
            a0, a1 = i * tau / n, (i + 1) * tau / n
            for j in range(k):
                b0, b1 = j * tau / k, (j + 1) * tau / k
                def p(a, b):
                    rr = r + t * cos(b)
                    return (x + rr * cos(a), y + t * sin(b), z + rr * sin(a))
                self.face([p(a0, b0), p(a0, b1), p(a1, b1), p(a1, b0)], c)

    def cone(self, x, y, z, r, h, c, n=12, top=0.):
        self.lathe(x, z, [(y, r, c), (y + h, max(top, .0005), c)], n)

    def wedge_star(self, x, y, z, r, c, depth=.01, k=5, inner=.45):
        pts = [(x + sin(j * pi / k) * r * (inner if j % 2 else 1), y + cos(j * pi / k) * r * (inner if j % 2 else 1)) for j in range(2 * k)]
        self.poly(pts, z + depth / 2, c, depth)

    def heart(self, x, y, z, r, c, depth=.01):
        pts = []
        for j in range(24):
            t = j / 24 * tau
            hx = 16 * sin(t) ** 3
            hy = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
            pts.append((x + hx / 17 * r, y + hy / 17 * r))
        self.poly(pts, z + depth / 2, c, depth)

    def rounded(self, x, y, z, w, h, d, c, r=.2):
        """A softened slab (superellipse) for gadgets and cushions."""
        self.soft(x, y, z, w, h, d, c, r, 12, 6)


def _export(model, name, folder):
    me = bpy.data.meshes.new(name)
    me.from_pydata(model.verts, [], model.faces)
    me.update()
    assert not me.validate(), name
    col = me.color_attributes.new(name='Enamel', type='BYTE_COLOR', domain='CORNER')
    me.color_attributes.active_color = col
    lut = {}
    for face, c in zip(me.polygons, model.colors):
        if c not in lut:
            lut[c] = tuple((v / 255) ** 2.2 for v in bytes.fromhex(c)) + (1.,)
        for i in face.loop_indices:
            col.data[i].color = lut[c]
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(folder / (name + '.glb')), use_selection=True,
                              export_vertex_color='ACTIVE', export_animations=False)
    bpy.data.objects.remove(obj)
    print('ASSET', name, len(me.polygons))


m = Arcade()


def send(name, folder=OUT):
    global m
    m.ship(name, folder)
    m = Arcade()


def prize(name):
    send(name, OUT / 'prizes')


# ════════════════════════════════════════════════════════════════════════
# PRIZES: six categories, five each, plus three claw-machine jackpots.
# Every prize sits on y=0, faces +Z and wears its category's ticket tag.
# ════════════════════════════════════════════════════════════════════════

# ── PLUSH ───────────────────────────────────────────────────────────────
def teddy():
    fur, muz = 'b97a45', 'f0cfa0'
    m.ball(0, .085, 0, .15, .16, .12, fur)
    m.ball(0, .2, .005, .14, .12, .115, fur)
    for s in S:
        m.ball(s * .055, .262, 0, .045, .045, .03, fur, 8, 4)
        m.dot(s * .055, .262, .014, .012, muz)
        m.ball(s * .085, .1, .02, .045, .08, .045, fur, 8, 4)
        m.ball(s * .045, .025, .045, .055, .045, .075, fur, 8, 4)
        m.dot(s * .045, .025, .082, .018, muz)
    m.ball(0, .085, .05, .08, .08, .03, muz, 8, 4)
    m.ball(0, .185, .055, .06, .042, .035, muz, 8, 4)
    m.dot(0, .2, .075, .012, black)
    m.eyes(0, .225, .055, .03, .009)
    for s in S:
        m.poly([(0, .15), (s * .045, .17), (s * .045, .13)], .068, red)
    m.dot(0, .15, .068, .01, cherry)
    m.tag(.06, .14, .06, 'plush')
    prize('prize_teddy')


def bunny():
    fur, inner = 'fff2f6', 'ffb3cc'
    m.ball(0, .08, 0, .14, .15, .12, fur)
    m.ball(0, .19, .005, .13, .11, .11, fur)
    for s in S:
        m.ball(s * .035, .3, -.005, .04, .14, .025, fur, 8, 5)
        m.ball(s * .035, .3, .008, .02, .1, .01, inner, 6, 4)
        m.ball(s * .07, .1, .025, .04, .07, .04, fur, 8, 4)
        m.ball(s * .045, .022, .04, .05, .04, .08, fur, 8, 4)
        m.dot(s * .045, .19, .06, .014, 'ffc4d6')
    m.dot(0, .07, -.065, .03, white)
    m.dot(0, .19, .062, .01, 'ff7fa8')
    m.eyes(0, .21, .05, .028, .009)
    m.tag(-.06, .13, .06, 'plush')
    prize('prize_bunny')


def frog():
    g, belly = '5ccb5f', 'd8f5a0'
    m.ball(0, .065, 0, .19, .12, .16, g)
    m.ball(0, .06, .04, .12, .08, .08, belly, 8, 4)
    for s in S:
        m.ball(s * .05, .135, .02, .06, .06, .06, g, 8, 4)
        m.dot(s * .05, .145, .048, .018, white)
        m.dot(s * .05, .147, .062, .009, black)
        m.ball(s * .085, .02, .05, .07, .03, .06, g, 8, 4)
        m.dot(s * .075, .1, .07, .012, 'ff9fb6')
    m.strand([(-.04, .095, .078), (0, .085, .084), (.04, .095, .078)], .004, '2a6a2c')
    m.tag(.08, .09, .05, 'plush')
    prize('prize_frog')


def dino():
    g, spot, belly = '7fd36a', '4ea64a', 'fff0b0'
    m.ball(0, .08, 0, .12, .13, .16, g)
    m.ball(0, .075, .045, .08, .1, .06, belly, 8, 4)
    m.ball(0, .17, .05, .1, .09, .12, g)
    m.strand([(0, .06, -.07), (0, .045, -.13), (0, .03, -.17)], .022, g)
    for i, (y, z) in enumerate([(.225, .02), (.195, -.03), (.15, -.07), (.1, -.11)]):
        m.cone(0, y, z, .018, .03, 'ffb347', 6)
    for s in S:
        m.ball(s * .045, .02, .02, .05, .045, .07, g, 8, 4)
        m.ball(s * .065, .1, .055, .03, .05, .03, g, 6, 4)
        m.dot(s * .06, .12, -.02, .015, spot)
    m.eyes(0, .19, .105, .028, .01)
    m.strand([(-.025, .155, .11), (0, .15, .113), (.025, .155, .11)], .003, '2c5a2a')
    m.tag(-.06, .1, .06, 'plush')
    prize('prize_dino')


def octopus():
    p1, p2 = 'b98cff', 'e3d2ff'
    m.ball(0, .13, 0, .15, .14, .14, p1)
    for k in range(8):
        a = k * tau / 8
        pts = [(cos(a) * r, y, sin(a) * r) for r, y in [(.05, .07), (.085, .04), (.11, .02), (.13, .028)]]
        m.strand(pts, .016, p1)
        m.dot(cos(a) * .13, .03, sin(a) * .13, .016, p2)
    for j in range(3):
        m.dot(-.03 + j * .03, .19, .05, .008, p2)
    m.eyes(0, .13, .068, .03, .011)
    m.dot(0, .105, .07, .008, 'ff6f9f')
    m.tag(.06, .17, .045, 'plush')
    prize('prize_octopus')


# ── TOYS ────────────────────────────────────────────────────────────────
def yoyo():
    a, b = 'ff3b5c', 'ffe45c'
    # two halves facing +Z
    for s in S:
        m.tube((0, .055, s * .012), (0, .055, s * .032), .052, a, 18)
        m.tube((0, .055, s * .033), (0, .055, s * .036), .04, b, 18)
        m.wedge_star(0, .055, s * .037 if s > 0 else -.04, .022, white, .003)
    m.tube((0, .055, -.012), (0, .055, .012), .012, white, 8)
    m.strand([(0, .067, 0), (.02, .1, 0), (.03, .14, .01), (.02, .17, 0)], .002, white)
    m.dot(.02, .172, 0, .008, white)
    m.tag(.05, .03, .02, 'toys')
    prize('prize_yoyo')


def rocket():
    body, fin, win = 'f2f4fa', 'ff3b5c', '3fd8ff'
    m.lathe(0, 0, [(.03, .028, steel), (.045, .04, body), (.15, .042, body), (.2, .03, body), (.24, .012, fin), (.255, .001, fin)], 14)
    m.ring_xy(0, .14, .041, .016, .004, steel, 12, 4)
    m.dot(0, .14, .036, .015, win)
    for k in range(3):
        a = k * tau / 3 + pi / 2
        x, z = cos(a), sin(a)
        m.face([(x * .04, .05, z * .04), (x * .085, .015, z * .085), (x * .08, .05, z * .08), (x * .04, .11, z * .04)], fin)
        m.face([(x * .04, .11, z * .04), (x * .08, .05, z * .08), (x * .085, .015, z * .085), (x * .04, .05, z * .04)], fin)
    m.cone(0, 0, 0, .022, .032, 'ffb347', 8)
    m.lathe(0, 0, [(.0, .016, lemon), (.03, .028, orange)], 8)
    m.tag(.045, .1, .03, 'toys')
    prize('prize_rocket')


def robot():
    tin, dark = 'c9d3e6', '5b6478'
    m.box(0, .085, 0, .1, .09, .07, tin)
    m.box(0, .09, .036, .06, .05, .004, '2b3350')
    for j in range(3):
        m.dot(-.018 + j * .018, .095, .04, .006, [red, lemon, lime][j])
    m.box(0, .165, 0, .08, .06, .065, tin)
    m.box(0, .165, .033, .06, .03, .004, '1b2140')
    for s in S:
        m.dot(s * .016, .167, .036, .008, cyan)
        m.box(s * .065, .09, 0, .022, .06, .03, dark)
        m.box(s * .065, .052, .005, .03, .018, .03, steel)
        m.box(s * .025, .02, 0, .035, .04, .05, dark)
        m.box(s * .025, .005, .01, .045, .012, .065, steel)
    m.tube((0, .195, 0), (0, .225, 0), .003, steel, 5)
    m.dot(0, .23, 0, .009, red)
    m.tube((-.052, .09, 0), (-.06, .09, 0), .008, steel, 6)
    m.box(.052, .1, -.04, .01, .03, .015, gold)
    m.tag(.055, .13, .04, 'toys')
    prize('prize_robot')


def top():
    m.lathe(0, 0, [(0, .002, black), (.015, .02, red), (.04, .05, red), (.055, .058, lemon), (.07, .05, cyan),
                   (.085, .02, cyan), (.09, .008, steel), (.13, .006, steel), (.135, .01, black)], 16)
    for k in range(6):
        a = k * tau / 6
        m.box(cos(a) * .052, .055, sin(a) * .052, .01, .014, .01, white)
    m.tag(.055, .06, .03, 'toys')
    prize('prize_top')


def bouncy():
    def swirl(i, j):
        return [red, lemon, cyan, lime, pink][(i // 2 + j) % 5]
    rows = []
    for j in range(9):
        b = pi * (j / 8 - .5)
        rows.append((0, .05 + .05 * sin(b), 0, .05 * cos(b) + .0005, .05 * cos(b) + .0005))
    m.ring_sweep(rows, red, 14, swirl)
    m.tag(.045, .07, .03, 'toys')
    prize('prize_bouncy')


def _ring_sweep(self, rows, c, n=18, color_fn=None):
    for j, (a, b) in enumerate(zip(rows, rows[1:])):
        for i in range(n):
            u, v = i * tau / n, (i + 1) * tau / n
            def p(r, t):
                x, y, z, rx, rz = r
                return (x + rx * cos(t), y, z + rz * sin(t))
            col = color_fn(i, j) if color_fn else c
            self.face([p(a, u), p(b, u), p(b, v), p(a, v)], col)


Arcade.ring_sweep = _ring_sweep


# ── SWEETS ──────────────────────────────────────────────────────────────
def lollipop():
    m.tube((0, 0, 0), (0, .15, 0), .006, white, 6)
    n = 28
    for i in range(n):
        a0, a1 = i * tau / n * 3, (i + 1) * tau / n * 3
        r0, r1 = .012 + .068 * i / n, .012 + .068 * (i + 1) / n
        for s in S:
            z = s * .0158
            pts = [(r0 * cos(a0), .21 + r0 * sin(a0), z), (r1 * cos(a1), .21 + r1 * sin(a1), z),
                   (r1 * cos(a1) * .82, .21 + r1 * sin(a1) * .82, z), (r0 * cos(a0) * .78, .21 + r0 * sin(a0) * .78, z)]
            m.face(pts if s > 0 else pts[::-1], [pink, white, cyan, lemon][i % 4])
    m.tube((0, .21, -.014), (0, .21, .014), .08, 'ff8fc4', 20)
    for s in S:
        m.poly([(0, .13), (s * .04, .155), (s * .04, .115)], .01, cyan)
    m.tag(.03, .12, .012, 'sweets')
    prize('prize_lollipop')


def gumball():
    m.box(0, .03, 0, .1, .06, .1, red)
    m.box(0, .03, .051, .03, .02, .004, steel)
    m.lathe(0, 0, [(.06, .045, steel), (.065, .05, steel)], 14)
    rows = []
    for j in range(8):
        b = pi * (j / 7 - .5)
        rows.append((0, .12 + .055 * sin(b), 0, .055 * cos(b) + .0005, .055 * cos(b) + .0005))
    m.ring_sweep(rows, 'cfefff', 14)
    for k in range(10):
        a, h = k * 2.4, .085 + (k % 5) * .014
        r = .043 * sqrt(1 - ((h - .12) / .056) ** 2) if abs(h - .12) < .055 else .02
        m.dot(cos(a) * r, h, sin(a) * r, .012, [red, lemon, lime, cyan, pink][k % 5])
    m.lathe(0, 0, [(.172, .02, red), (.185, .012, red), (.19, .001, red)], 10)
    m.tag(.055, .05, .052, 'sweets')
    prize('prize_gumball')


def taffy():
    c1, c2 = 'ffb3d1', 'fff1d6'
    m.ball(0, .035, 0, .1, .055, .055, c1, 12, 6, .8)
    for i in range(5):
        x = -.04 + i * .02
        m.box(x, .035, .028, .004, .05, .002, c2)
    for s in S:
        m.face([(s * .05, .05, -.02), (s * .085, .065, -.03), (s * .085, .005, -.03), (s * .05, .02, -.02)][::s], c1)
        m.face([(s * .05, .05, .02), (s * .085, .065, .03), (s * .085, .005, .03), (s * .05, .02, .02)][::-s], c1)
        m.face([(s * .05, .05, .02), (s * .085, .065, .03), (s * .085, .065, -.03), (s * .05, .05, -.02)][::-s], tint(c1, 1.1))
    m.tag(0, .07, .025, 'sweets', .9)
    prize('prize_taffy')


def cotton_candy():
    m.cone(0, 0, 0, .006, .16, 'fff1d6', 10, .022)
    m.lathe(0, 0, [(.0, .006, 'e8d8b8'), (.16, .022, 'e8d8b8')], 10)
    for (x, y, z, r, c) in [(0, .2, 0, .07, 'ff9fd0'), (.04, .23, .02, .05, 'ffc4e3'), (-.04, .22, -.01, .055, 'b9e3ff'),
                            (0, .26, -.02, .05, 'ffb3d9'), (.02, .19, .05, .045, 'd2ecff'), (-.03, .18, .04, .04, 'ffd6ec')]:
        m.ball(x, y, z, r * 2, r * 1.8, r * 2, c, 9, 5, .9)
    m.tag(.03, .1, .015, 'sweets')
    prize('prize_cotton_candy')


def rock_candy():
    m.tube((0, 0, 0), (0, .24, 0), .005, 'c49a62', 6)
    for k in range(22):
        y = .1 + k * .0062
        a = k * 2.1
        c = ['8fd3ff', 'b9e8ff', 'cfefff', 'a8f0ff'][k % 4]
        x, z = cos(a) * .018, sin(a) * .018
        m.box(x, y, z, .026, .02, .022, c)
    m.tag(.03, .06, .01, 'sweets')
    prize('prize_rock_candy')


# ── GAGS ────────────────────────────────────────────────────────────────
def rubber_chicken():
    y1, y2 = 'ffd84a', 'f2b92a'
    m.ball(0, .035, 0, .07, .05, .22, y1, 10, 5)
    m.strand([(0, .045, .1), (0, .07, .14), (0, .085, .165)], .016, y1)
    m.ball(0, .09, .18, .045, .05, .055, y1, 8, 4)
    m.face([(-.01, .09, .2), (.01, .09, .2), (0, .085, .235)], orange)
    m.face([(.01, .09, .2), (-.01, .09, .2), (0, .095, .23)], orange)
    m.ball(0, .12, .175, .012, .03, .03, red, 6, 4)
    m.ball(0, .07, .195, .01, .02, .012, red, 6, 4)
    for s in S:
        m.dot(s * .018, .1, .195, .006, black)
        m.strand([(s * .015, .02, -.08), (s * .02, .005, -.13), (s * .03, .003, -.15)], .006, orange)
        m.ball(s * .035, .04, -.01, .015, .03, .09, y2, 6, 4)
    m.tag(.04, .05, .07, 'gags')
    prize('prize_rubber_chicken')


def groucho():
    m.box(0, .06, 0, .15, .012, .01, black)
    for s in S:
        m.ring_xy(s * .035, .055, .005, .024, .005, black, 14, 4)
        m.oval(s * .035, .055, .006, .02, .02, 'cfefff', 12)
        m.box(s * .075, .06, -.05, .006, .01, .1, black)
        m.ball(s * .022, .015, .03, .045, .018, .02, '3a2216', 8, 4)
    m.ball(0, .03, .035, .035, .045, .045, 'ffb08a', 8, 5)
    m.ball(0, .085, .015, .14, .012, .02, '3a2216', 10, 4, .6)
    m.tag(.07, .02, .01, 'gags')
    prize('prize_groucho')


def whoopee():
    c = 'ff4a7a'
    m.ball(0, .025, 0, .16, .05, .16, c, 14, 6, .9)
    m.ball(0, .022, .095, .05, .03, .06, c, 8, 4)
    m.ball(0, .045, .01, .08, .006, .08, 'ff8fb0', 10, 3, .9)
    m.tag(.06, .05, .03, 'gags')
    prize('prize_whoopee')


def sticky_hand():
    g = '38e05a'
    m.strand([(0, .004, -.1), (.01, .004, -.05), (-.01, .004, 0), (0, .006, .04)], .005, g)
    m.ball(0, .008, .07, .05, .014, .055, g, 8, 4)
    for k in range(5):
        a = -0.9 + k * .45
        m.strand([(sin(a) * .02, .008, .085 + cos(a) * .015), (sin(a) * .045, .008, .09 + cos(a) * .045)], .008, g)
    m.box(0, .006, -.115, .04, .01, .03, white)
    m.tag(.02, .02, -.1, 'gags')
    prize('prize_sticky_hand')


def kazoo():
    m.lathe(0, 0, [(0, .012, red), (.03, .016, red), (.1, .022, red), (.12, .02, red)], 12)
    m.tube((0, .085, 0), (0, .085, .028), .012, lemon, 10)
    m.disc(0, .085, .03, .01, .002, white)
    m.tag(.03, .04, .015, 'gags')
    _lay_down(m)
    prize('prize_kazoo')


def _lay_down(model):
    """Rotate a model 90 degrees so its +Y axis points along +Z (lying on the floor)."""
    vs = []
    for (x, nz, y) in model.verts:  # stored as (x, -z, y)
        z = -nz
        y2, z2 = z + .025, y - .06
        vs.append((x, -z2, y2))
    model.verts[:] = vs


# ── BLING ───────────────────────────────────────────────────────────────
def ring():
    m.ring_xy(0, .04, 0, .03, .007, gold, 18, 5)
    m.box(0, .074, 0, .02, .008, .016, gold)
    m.lathe(0, 0, [(.074, .008, violet), (.084, .022, 'd2b8ff'), (.094, .016, violet), (.108, .001, purple)], 8)
    m.tag(.04, .02, .01, 'bling')
    prize('prize_ring')


def tiara():
    for i in range(14):
        a0, a1 = pi * (.1 + .8 * i / 14), pi * (.1 + .8 * (i + 1) / 14)
        m.face([(cos(a0) * .08, .01, -sin(a0) * .05 + .04), (cos(a1) * .08, .01, -sin(a1) * .05 + .04),
                (cos(a1) * .08, .03, -sin(a1) * .05 + .04), (cos(a0) * .08, .03, -sin(a0) * .05 + .04)], 'e8ecf5')
    m.poly([(-.07, .03), (-.05, .06), (-.03, .035), (-.015, .075), (0, .095), (.015, .075), (.03, .035), (.05, .06), (.07, .03)], .012, 'e8ecf5', .006)
    for x, y, c in [(0, .075, pink), (-.05, .05, sky), (.05, .05, sky), (-.015, .055, violet), (.015, .055, violet)]:
        m.dot(x, y, .014, .008, c)
    m.tag(.06, .02, .02, 'bling')
    prize('prize_tiara')


def wand():
    m.tube((0, 0, 0), (0, .2, 0), .006, 'ff9fd0', 6)
    m.strand([(0, .05, 0), (.008, .1, .004), (-.008, .15, -.004), (0, .2, 0)], .0025, white)
    m.wedge_star(0, .245, 0, .055, gold, .018)
    m.wedge_star(0, .245, .01, .03, lemon, .004)
    for s in S:
        m.strand([(0, .2, 0), (s * .03, .17, .005), (s * .04, .12, .0)], .003, pink)
    m.tag(.025, .1, .008, 'bling')
    prize('prize_wand')


def heart_shades():
    for s in S:
        m.heart(s * .036, .06, .006, .03, 'ff3b8f', .008)
        m.heart(s * .036, .06, .011, .022, '3a1440', .002)
        m.box(s * .075, .07, -.05, .006, .008, .1, 'ff3b8f')
    m.box(0, .068, .006, .02, .006, .006, 'ff3b8f')
    m.tag(.07, .03, .01, 'bling')
    prize('prize_heart_shades')


def charm_bracelet():
    m.ring_xy(0, .085, 0, .045, .007, chrome, 20, 5)
    for k, (c, sh) in enumerate([(pink, 'heart'), (lemon, 'star'), (cyan, 'ball'), (violet, 'heart'), (lime, 'star')]):
        a = pi * (1.15 + .7 * k / 4)
        x, y = cos(a) * .05, .085 + sin(a) * .05
        m.tube((x, y, 0), (x * 1.25, .085 + sin(a) * .062 - .008, 0), .002, chrome, 4)
        x2, y2 = x * 1.28, .085 + sin(a) * .064 - .016
        if sh == 'heart':
            m.heart(x2, y2, -.004, .014, c, .008)
        elif sh == 'star':
            m.wedge_star(x2, y2, -.004, .015, c, .008)
        else:
            m.dot(x2, y2, 0, .011, c)
    m.tag(.06, .12, .01, 'bling')
    prize('prize_charm_bracelet')


# ── RETRO ───────────────────────────────────────────────────────────────
def handheld():
    shell = 'b9b3d6'
    m.rounded(0, .09, 0, .1, .17, .03, shell, .25)
    m.box(0, .125, .016, .075, .062, .004, '2a2440')
    m.box(0, .125, .0185, .06, .048, .002, '9bd36a')
    for x, y in [(-.012, .13), (.008, .118), (-.004, .138)]:
        m.box(x, y, .02, .008, .008, .001, '3d6b2a')
    m.box(-.025, .05, .017, .028, .009, .005, ink)
    m.box(-.025, .05, .017, .009, .028, .005, ink)
    for x, y in [(.022, .045), (.035, .058)]:
        m.dot(x, y, .016, .007, cherry)
    for x in [-.006, .008]:
        m.box(x, .022, .016, .012, .004, .003, steel)
    m.tag(.055, .15, .01, 'retro')
    prize('prize_handheld')


def cartridge():
    shell = '5b5a6e'
    m.box(0, .06, 0, .09, .11, .018, shell)
    m.box(0, .118, 0, .07, .012, .016, shell)
    m.box(0, .065, .0095, .07, .06, .002, 'ffd23c')
    m.box(0, .075, .011, .055, .02, .002, ink)
    m.wedge_star(0, .055, .011, .012, red, .002)
    for i in range(5):
        m.box(-.03 + i * .015, .006, .0, .008, .012, .016, gold)
    m.tag(.05, .1, .01, 'retro')
    prize('prize_cartridge')


def joystick():
    m.box(0, .02, 0, .1, .04, .07, black)
    m.box(0, .041, 0, .09, .004, .06, cherry)
    m.tube((0, .04, 0), (0, .11, 0), .006, steel, 8)
    m.dot(0, .12, 0, .02, red)
    m.disc(.032, .045, .015, .01, .008, lemon, 10)
    m.disc(.032, .045, -.012, .01, .008, cyan, 10)
    m.tag(-.055, .03, .03, 'retro')
    prize('prize_joystick')


def pixel_heart():
    px = .014
    rows = ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == '1':
                hi = (i, j) in [(1, 1), (2, 1), (1, 2)]
                m.box((i - 3) * px, .095 - j * px, 0, px, px, .02, 'ffd0dc' if hi else 'ff3b5c')
    m.box(0, .005, 0, .03, .01, .03, ink)
    m.tube((0, .01, 0), (0, .02, 0), .004, ink, 5)
    m.tag(.05, .03, .01, 'retro')
    prize('prize_pixel_heart')


def token_roll():
    m.tube((0, .02, -.06), (0, .02, .06), .02, 'e8c24a', 14)
    m.tube((0, .02, -.064), (0, .02, -.06), .017, 'ffe08a', 14)
    m.tube((0, .02, .06), (0, .02, .064), .017, 'ffe08a', 14)
    m.tube((0, .02, -.03), (0, .02, .03), .0205, cherry, 14)
    m.tube((.04, .004, .03), (.04, .008, .03), .018, 'ffd23c', 14)
    m.tube((.05, .004, -.01), (.05, .008, -.01), .018, 'ffd23c', 14)
    m.tag(-.03, .045, .0, 'retro')
    prize('prize_token_roll')


# ── JACKPOTS ────────────────────────────────────────────────────────────
def trophy():
    g, g2 = 'ffcc3d', 'e0a21f'
    m.box(0, .03, 0, .16, .06, .16, '3a2466')
    m.box(0, .066, .081, .1, .025, .003, g)
    m.lathe(0, 0, [(.06, .05, g2), (.08, .03, g), (.13, .014, g), (.16, .03, g2), (.2, .06, g), (.3, .085, g), (.34, .09, g2), (.345, .08, g2)], 18)
    for s in S:
        m.strand([(s * .07, .29, 0), (s * .11, .28, 0), (s * .115, .24, 0), (s * .08, .21, 0)], .009, g)
    m.wedge_star(0, .26, .07, .03, white, .006)
    m.wedge_star(0, .4, 0, .045, g, .02)
    m.tube((0, .345, 0), (0, .36, 0), .008, g2, 6)
    prize('prize_trophy')


def unicorn():
    fur, mane, horn = 'fff6fb', ['ff8fc4', 'b98cff', '8fd3ff', 'ffe45c'], 'ffd23c'
    m.ball(0, .14, 0, .26, .22, .34, fur, 12, 7)
    m.ball(0, .3, .15, .18, .2, .18, fur, 12, 7)
    m.ball(0, .255, .235, .09, .07, .07, 'ffe6f2', 9, 5)
    for s in S:
        m.dot(s * .02, .25, .27, .007, 'd88aa8')
    for s in S:
        for k in (1, -1):
            m.ball(s * .08, .05, k * .1, .08, .12, .08, fur, 8, 5)
            m.ball(s * .08, .005, k * .1, .085, .02, .085, 'c9a0ff', 8, 3)
        m.ball(s * .05, .41, .12, .04, .07, .03, fur, 8, 4)
        m.dot(s * .055, .3, .235, .022, black)
        m.dot(s * .06, .31, .25, .008, white)
        m.dot(s * .075, .265, .23, .02, 'ffb3cc')
    m.cone(0, .4, .17, .025, .12, horn, 10)
    for k in range(4):
        m.ring_xz(0, .42 + k * .025, .17, .022 - k * .005, .004, 'ffe9a0', 10, 3)
    for k, c in enumerate(mane):
        m.ball(0, .4 - k * .06, .06 - k * .04, .07, .08, .08, c, 8, 4)
        m.ball(0, .2 - k * .02, -.18 - k * .04, .06, .09, .06, c, 8, 4)
    prize('prize_unicorn')


def crown():
    g = 'ffcc3d'
    rows = []
    n = 18
    for i in range(n):
        a0, a1 = i * tau / n, (i + 1) * tau / n
        r = .085
        for y0, y1, c in [(0, .03, 'c62a4a'), (.03, .11, g)]:
            m.face([(cos(a0) * r, y0, sin(a0) * r), (cos(a0) * r, y1, sin(a0) * r), (cos(a1) * r, y1, sin(a1) * r), (cos(a1) * r, y0, sin(a1) * r)], c)
    for k in range(6):
        a = k * tau / 6
        x, z = cos(a) * .088, sin(a) * .088
        m.cone(x, .11, z, .022, .07, g, 6)
        m.dot(x, .185, z, .012, 'e6f4ff')
        m.dot(cos(a + .52) * .089, .065, sin(a + .52) * .089, .012, ['ff3b5c', '3fd8ff', '9be84a'][k % 3])
    m.ball(0, .09, 0, .15, .1, .15, '8a1f3e', 10, 5)
    m.dot(0, .15, 0, .025, 'ffe9a0')
    prize('prize_crown')


PRIZES = [teddy, bunny, frog, dino, octopus, yoyo, rocket, robot, top, bouncy,
          lollipop, gumball, taffy, cotton_candy, rock_candy, rubber_chicken, groucho, whoopee, sticky_hand, kazoo,
          ring, tiara, wand, heart_shades, charm_bracelet, handheld, cartridge, joystick, pixel_heart, token_roll,
          trophy, unicorn, crown]


if __name__ == '__main__':
    which = sys.argv[1:] or ['all']
    for fn in PRIZES:
        if 'all' in which or 'prizes' in which or fn.__name__ in which:
            fn()
    import arcade_props
    arcade_props.run(which)
