"""Dad's garage, the house front and the story props. Vertex-painted pieces in the arcade kit style.
Run with Blender's Python module:  python3 art_pipeline/garage.py [items|room|story|outside|<function names>]
Godot coordinates: +Y up, +Z faces the viewer. Pieces sit on y=0 unless noted.
Godot loads them with assets/shaders/garage_paint.gdshader (real-world colours, grime).
"""
import sys
from math import pi, tau, sin, cos, sqrt, atan2
from pathlib import Path
from random import Random
sys.path.insert(0, str(Path(__file__).parent))
import bpy
from arcade import Arcade, _export, ROOT, tint

GARAGE = ROOT / 'assets/models/garage'
ITEMS = GARAGE / 'items'
STORY = ROOT / 'assets/models/story'
for d in (GARAGE, ITEMS, STORY):
    d.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(504)
rnd, pick = rng.uniform, rng.choice
S = (-1, 1)

# ── palette: a real garage, a little worn ────────────────────────────────
black = '1c1b1d'
rubber = '2b2a2e'
steel = 'a9adb3'
chrome = 'd2d6db'
gunmetal = '5d6168'
iron = '44474d'
rust = '8a4a2a'
brass = 'b98b3a'
copper = 'b8693c'
wood = '9c7046'
plywood = 'c9a26e'
oak = '7a5230'
cardboard = 'b48a58'
kraft = 'c69c66'
tape = 'd8c59a'
red = 'b8322d'
cherry = '9e2622'
orange = 'd8742a'
yellow = 'e0b62c'
lemon = 'e8d46a'
green = '4f8a3e'
olive = '6d7a3b'
teal = '2f7a7a'
blue = '35609c'
navy = '263a63'
sky = '8fb4d8'
white = 'efece4'
cream = 'e7dcc4'
paper = 'efe6cf'
grey = '8d8a86'
concrete = '9a958c'
pink = 'd47a8e'
purple = '6c4f8f'
skin = 'e9c7b0'


class Kit(Arcade):
    def prism(self, pts, y0, y1, c, side=.72):
        """Vertical extrusion of an XZ outline (pts in order around the shape)."""
        top = [(x, y1, z) for x, z in pts]
        bot = [(x, y0, z) for x, z in pts]
        self.face_up(top, c, 1)
        self.face_up(bot, tint(c, .55), -1)
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            self.face_out([bot[i], bot[j], top[j], top[i]], tint(c, side), pts)

    def face_up(self, pts, c, sign):
        a, b, cc = pts[0], pts[1], pts[2]
        ny = (b[2] - a[2]) * (cc[0] - a[0]) - (b[0] - a[0]) * (cc[2] - a[2])
        self.face(pts if ny * sign > 0 else pts[::-1], c)

    def face_out(self, quad, c, outline):
        cx = sum(p[0] for p in outline) / len(outline)
        cz = sum(p[1] for p in outline) / len(outline)
        a, b, cc = quad[0], quad[1], quad[2]
        ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
        vx, vy, vz = cc[0] - a[0], cc[1] - a[1], cc[2] - a[2]
        nx, nz = uy * vz - uz * vy, ux * vy - uy * vx
        mx, mz = (a[0] + b[0]) / 2 - cx, (a[2] + b[2]) / 2 - cz
        self.face(quad if nx * mx + nz * mz > 0 else quad[::-1], c)

    def rect_pts(self, x, z, w, d, yaw=0.):
        pts = []
        for px, pz in [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]:
            pts.append((x + px * cos(yaw) - pz * sin(yaw), z + px * sin(yaw) + pz * cos(yaw)))
        return pts

    def round_pts(self, x, z, rx, rz, n=14, phase=0.):
        return [(x + rx * cos(phase + i * tau / n), z + rz * sin(phase + i * tau / n)) for i in range(n)]

    def stadium(self, x, z, length, r, n=6):
        """Rounded slot outline along X."""
        pts = []
        for i in range(n + 1):
            a = -pi / 2 + i * pi / n
            pts.append((x + length / 2 + r * cos(a), z + r * sin(a)))
        for i in range(n + 1):
            a = pi / 2 + i * pi / n
            pts.append((x - length / 2 + r * cos(a), z + r * sin(a)))
        return pts

    def hcyl(self, x, y, z, r, length, c, axis='x', n=12):
        if axis == 'x':
            self.tube((x - length / 2, y, z), (x + length / 2, y, z), r, c, n)
        else:
            self.tube((x, y, z - length / 2), (x, y, z + length / 2), r, c, n)

    def hex_nut(self, x, y, z, r, h, c, hole=.45):
        self.prism(self.round_pts(x, z, r, r, 6, pi / 6), y, y + h, c)
        self.disc(x, y + h + .0006, z, r * hole, .001, tint(c, .35), 10)

    def letters(self, x, y, z, text, s, c):
        """Chunky block letters on a +Z face (for labels painted on things)."""
        glyphs = {
            'K': ['1..1', '1.1.', '11..', '1.1.', '1..1'], 'E': ['111', '1..', '11.', '1..', '111'],
            'P': ['11.', '1.1', '11.', '1..', '1..'], 'A': ['.1.', '1.1', '111', '1.1', '1.1'],
            'L': ['1..', '1..', '1..', '1..', '111'], 'I': ['111', '.1.', '.1.', '.1.', '111'],
            'C': ['.11', '1..', '1..', '1..', '.11'], 'H': ['1.1', '1.1', '111', '1.1', '1.1'],
            'N': ['1..1', '11.1', '1.11', '1..1', '1..1'], 'T': ['111', '.1.', '.1.', '.1.', '.1.'],
            'S': ['.11', '1..', '.1.', '..1', '11.'], 'R': ['11.', '1.1', '11.', '1.1', '1.1'],
            'O': ['.1.', '1.1', '1.1', '1.1', '.1.'], 'G': ['.11', '1..', '1.1', '1.1', '.11'],
            'D': ['11.', '1.1', '1.1', '1.1', '11.'], 'M': ['1...1', '11.11', '1.1.1', '1...1', '1...1'],
            'X': ['1.1', '1.1', '.1.', '1.1', '1.1'], 'U': ['1.1', '1.1', '1.1', '1.1', '111'],
            ' ': ['.', '.', '.', '.', '.'], '!': ['1', '1', '1', '.', '1'],
        }
        total = sum(len(glyphs.get(ch, glyphs[' '])[0]) + 1 for ch in text) - 1
        cx = x - total * s / 2
        for ch in text:
            g = glyphs.get(ch, glyphs[' '])
            for r, row in enumerate(g):
                for k, v in enumerate(row):
                    if v == '1':
                        self.box(cx + (k + .5) * s, y + (2 - r) * s, z, s * 1.02, s * 1.02, s * .3, c)
            cx += (len(g[0]) + 1) * s


m = Kit()


def send(name, folder=GARAGE):
    global m
    m.ship(name, folder)
    m = Kit()


def item(name):
    send(name, ITEMS)


def story(name):
    send(name, STORY)


# ═════════════════════════════════════════════════════════════════════════
# ITEMS: small things to pick up. Each lies naturally on y=0 (flat on the floor) and is
# about real size; fasteners are drawn 1.6x so they read in first person.
# ═════════════════════════════════════════════════════════════════════════
def wrench():
    m.prism(m.stadium(0, 0, .15, .011, 4), 0, .006, chrome)
    for s in S:
        x = s * .1
        pts = m.round_pts(x, 0, .026, .026, 12)
        m.prism(pts, 0, .007, chrome)
    m.prism(m.round_pts(.1, 0, .013, .013, 6, pi / 6), .0071, .0072, black)    # box end
    m.prism([(-.13, -.009), (-.11, -.009), (-.11, .009), (-.13, .009)], .0071, .0072, black)  # open jaw
    item('wrench')


def screwdriver():
    m.tube((-.11, .014, 0), (-.03, .014, 0), .014, pick([red, yellow, blue]), 8)
    m.tube((-.115, .014, 0), (-.11, .014, 0), .012, black, 8)
    m.tube((-.03, .014, 0), (.09, .014, 0), .0035, chrome, 6)
    m.box(.095, .014, 0, .012, .002, .006, chrome)
    item('screwdriver')


def hammer():
    m.tube((-.14, .012, 0), (.09, .012, 0), .011, oak, 8)
    m.tube((-.15, .012, 0), (-.06, .012, 0), .0125, black, 8)
    m.box(.11, .016, 0, .03, .03, .1, iron)
    m.box(.11, .016, .06, .026, .026, .03, iron)
    m.tube((.11, .016, -.05), (.115, .02, -.09), .009, iron, 6)
    item('hammer')


def pliers():
    for s in S:
        m.tube((-.11, .008, s * .022), (-.02, .008, s * .006), .007, red, 6)
        m.tube((-.02, .008, s * .006), (.06, .008, -s * .004), .006, steel, 6)
    m.disc(-.015, .008, 0, .012, .014, gunmetal, 8)
    item('pliers')


def tape_measure():
    m.rounded(0, .03, 0, .075, .06, .04, yellow, .3)
    m.disc(0, .03, .021, .022, .004, black, 12)
    m.box(.035, .006, 0, .03, .004, .02, chrome)
    m.box(.05, .006, 0, .004, .01, .022, black)
    item('tape_measure')


def handsaw():
    m.prism([(-.02, -.012), (.3, -.004), (.3, .02), (-.02, .06)], 0, .002, chrome)
    for i in range(18):
        x = -.015 + i * .0175
        m.prism([(x, -.012), (x + .009, -.019), (x + .0175, -.012)], 0, .002, steel)
    m.prism([(-.13, -.01), (-.02, -.02), (-.02, .07), (-.12, .06)], 0, .02, red)
    m.prism([(-.105, .005), (-.05, 0), (-.05, .04), (-.1, .04)], .0201, .0202, black)
    item('handsaw')


def screw():
    m.cone(0, .0, 0, .0015, .006, steel, 6)
    m.cyl(0, .006, 0, .0028, .03, steel, 6)
    for i in range(7):
        m.ring_xz(0, .009 + i * .0035, 0, .0028, .0009, chrome, 6, 3)
    m.cyl(0, .036, 0, .006, .003, chrome, 10)
    m.box(0, .0394, 0, .009, .0012, .0012, black)
    _lay_down()
    item('screw')


def nail():
    m.cone(0, -.004, 0, .0001, .004, steel, 5)
    m.cyl(0, 0, 0, .0016, .05, steel, 6)
    m.cyl(0, .05, 0, .0042, .0012, steel, 10)
    _lay_down()
    item('nail')


def bolt():
    m.cyl(0, 0, 0, .0045, .04, gunmetal, 8)
    for i in range(9):
        m.ring_xz(0, .003 + i * .0035, 0, .0045, .0011, steel, 8, 3)
    m.hex_nut(0, .04, 0, .0085, .006, gunmetal, .01)
    _lay_down()
    item('bolt')


def nut():
    m.hex_nut(0, 0, 0, .009, .007, steel, .5)
    item('nut')


def washer():
    m.ring_xz(0, .0012, 0, .0075, .0018, chrome, 14, 4)
    item('washer')


def _lay_down():
    """Rotate the whole model so its long axis lies along X (fasteners stand up when authored)."""
    m.verts = [(y if False else x, y, z) for x, y, z in m.verts]
    # Model stores Blender coords (x, -z, y); rotate about Blender Y: (x, y, z) -> (z, y, -x)
    m.verts = [(z, y, -x) for x, y, z in m.verts]


def oil_jug():
    m.rounded(0, .13, 0, .15, .26, .09, '1f1f22', .35)
    m.cyl(-.045, .25, 0, .018, .04, '1f1f22', 10)
    m.cyl(-.045, .29, 0, .02, .02, yellow, 10)
    m.box(.045, .19, 0, .035, .09, .05, '1f1f22')  # handle
    m.box(0, .12, .046, .11, .1, .002, yellow)
    m.box(0, .135, .0475, .08, .02, .001, black)
    item('oil_jug')


def antifreeze():
    m.rounded(0, .14, 0, .16, .28, .09, '3fa65a', .35)
    m.cyl(-.05, .27, 0, .02, .04, '3fa65a', 10)
    m.cyl(-.05, .31, 0, .022, .02, yellow, 10)
    m.box(.05, .2, 0, .035, .09, .05, '3fa65a')
    m.box(0, .12, .046, .12, .11, .002, white)
    m.box(0, .15, .0475, .09, .025, .001, green)
    item('antifreeze')


def spray_can():
    c = pick([red, blue, white, '2b2b2b'])
    m.cyl(0, 0, 0, .033, .17, c, 14)
    m.lathe(0, 0, [(.17, .033, chrome), (.19, .024, chrome), (.195, .01, chrome)], 14)
    m.cyl(0, .19, 0, .021, .035, tint(c, 1.2), 12)
    m.box(0, .09, .033, .05, .06, .002, white)
    item('spray_can')


def paint_can():
    m.cyl(0, 0, 0, .085, .19, chrome, 18)
    m.cyl(0, .19, 0, .085, .006, steel, 18)
    m.cyl(0, .055, 0, .0858, .1, pick([sky, pink, lemon, '7aa07a']), 18)
    m.tube((-.085, .17, 0), (0, .25, 0), .003, steel, 4)
    m.tube((0, .25, 0), (.085, .17, 0), .003, steel, 4)
    for i in range(5):
        m.tube((-.06 + i * .03, .195, .05), (-.06 + i * .03, .12, .084), .004, pick([sky, pink, lemon]), 4)
    item('paint_can')


def trowel():
    m.prism([(0, -.035), (.14, -.02), (.17, 0), (.14, .02), (0, .035)], .006, .009, steel)
    m.tube((-.01, .008, 0), (-.04, .014, 0), .005, steel, 6)
    m.tube((-.04, .015, 0), (-.15, .015, 0), .015, green, 8)
    item('trowel')


def work_gloves():
    for s in S:
        z = s * .035
        z = s * .042
        m.rounded(0, .013, z, .1, .024, .07, tan, .5)
        for f in range(4):
            m.tube((.045, .013, z - .024 + f * .016), (.085 + (f in (1, 2)) * .008, .012, z - .025 + f * .016), .0075, tan, 6)
        m.tube((.0, .013, z + s * .03), (.035, .012, z + s * .048), .008, tan, 6)
        m.box(-.065, .013, z, .035, .026, .072, brown)
    item('work_gloves')


tan = 'c8a476'
brown = '7c5434'


def flower_pot():
    m.lathe(0, 0, [(0, .05, '9b4d2b'), (.11, .07, 'b45f37'), (.11, .078, 'b45f37'), (.135, .078, 'a85533'), (.135, .07, '7a3a20')], 14)
    m.cyl(0, .1, 0, .066, .012, '3d2c20', 14)
    for i in range(4):
        a = i * tau / 4 + .3
        m.tube((0, .11, 0), (cos(a) * .05, .2, sin(a) * .05), .003, '6b5a3a', 4)
    item('flower_pot')


def hose_nozzle():
    m.tube((0, .02, 0), (.12, .02, 0), .014, green, 10)
    m.tube((.12, .02, 0), (.15, .02, 0), .009, chrome, 10)
    m.tube((0, .02, 0), (-.03, -.0, 0), .012, black, 8)
    m.tube((.02, .03, 0), (-.02, .07, 0), .009, green, 8)
    m.tube((-.02, .07, 0), (.03, .07, 0), .008, black, 6)
    _sit()
    item('hose_nozzle')


def _sit():
    low = min(v[2] for v in m.verts)
    m.verts = [(x, y, z - low) for x, y, z in m.verts]


def baseball():
    m.ball(0, .037, 0, .074, .074, .074, white, 12, 6)
    for k in range(16):
        a = k * tau / 16
        m.tube((cos(a) * .037, .037 + sin(a * 2) * .012, sin(a) * .037 * .96),
               (cos(a + tau / 16) * .037, .037 + sin((a + tau / 16) * 2) * .012, sin(a + tau / 16) * .037 * .96), .0025, red, 4)
    item('baseball')


def bike_helmet():
    m.soft(0, .02, 0, .21, .24, .27, pink, .85, 16, 8)
    _cut_below()
    for i in range(3):
        x = -.05 + i * .05
        m.soft(x, .128, 0, .022, .012, .17, black, .9, 6, 2)
    m.soft(0, .01, 0, .2, .02, .26, '3a2a33', .9, 14, 2)
    m.tube((-.09, .01, .02), (-.1, -.0, .1), .004, black, 4)
    m.tube((.09, .01, .02), (.1, .0, .1), .004, black, 4)
    item('bike_helmet')


def _cut_below():
    m.verts = [(x, y, max(z, 0.0)) for x, y, z in m.verts]


def frisbee():
    m.lathe(0, 0, [(0, .1, 'e8622c'), (.012, .113, 'e8622c'), (.025, .11, 'f17a3c'), (.027, .06, 'f17a3c'), (.027, 0, 'f39050')], 20)
    item('frisbee')


def fishing_reel():
    m.disc(0, .04, 0, .036, .03, gunmetal, 14)
    m.disc(0, .04, .016, .03, .004, chrome, 14)
    m.tube((0, .04, .02), (.03, .04, .04), .004, chrome, 6)
    m.tube((.03, .04, .04), (.03, .065, .045), .006, black, 6)
    m.box(0, .005, -.01, .02, .01, .07, gunmetal)
    m.tube((0, .04, -.012), (0, .012, -.012), .006, gunmetal, 6)
    item('fishing_reel')


def soda_can():
    c = pick([red, '2d6bb5', '3a9a52', orange])
    # crushed: an hourglass squashed flat
    m.lathe(0, 0, [(0, .032, chrome), (.02, .033, c), (.05, .02, c), (.065, .03, c), (.1, .032, c), (.11, .026, chrome)], 12)
    m.verts = [(x * 1.0, y * 1.0, z) for x, y, z in m.verts]
    m.verts = [(z, y, -x) for x, y, z in m.verts]
    _squash(.55)
    _sit()
    item('soda_can')


def _squash(k):
    m.verts = [(x, y * k if True else y, z) for x, y, z in m.verts]


def greasy_rag():
    pts = [(cos(a) * r, sin(a) * r * .8) for a, r in [(i * tau / 12, rnd(.07, .11)) for i in range(12)]]
    m.prism(pts, 0, .01, 'c2b8a3')
    for i in range(5):
        a = rnd(0, tau)
        m.soft(cos(a) * .03, .012, sin(a) * .03, rnd(.03, .07), .006, rnd(.03, .06), '4a3d2c', .9, 8, 3)
    for i in range(3):
        m.soft(rnd(-.05, .05), .015, rnd(-.04, .04), .05, .02, .04, 'b0a690', .7, 8, 3)
    item('greasy_rag')


def crumpled_paper():
    m.soft(0, .035, 0, .08, .065, .07, paper, .9, 9, 5)
    m.verts = [(x + rnd(-.008, .008), y + rnd(-.008, .008), z + rnd(-.008, .008)) for x, y, z in m.verts]
    _sit()
    item('crumpled_paper')


def pizza_box():
    m.box(0, .02, 0, .34, .04, .34, kraft)
    m.box(0, .0405, 0, .3, .001, .3, tint(kraft, 1.08))
    m.box(0, .0412, -.1, .24, .001, .05, red)
    m.box(0, .0412, -.04, .12, .001, .03, white)
    m.soft(.08, .042, -.07, .08, .002, .06, '8a5a2c', .9, 8, 2)  # grease spot
    item('pizza_box')


def cardboard_scrap():
    m.prism([(-.12, -.08), (.14, -.1), (.12, .09), (-.1, .1)], 0, .006, cardboard)
    m.box(.02, .0062, 0, .2, .0008, .04, tape)
    item('cardboard_scrap')


def toy_truck():
    m.box(0, .04, 0, .16, .04, .07, red)
    m.box(.045, .075, 0, .06, .04, .066, red)
    m.box(.06, .078, 0, .03, .028, .068, sky)
    for x in (-.05, .05):
        for s in S:
            m.disc(x, .018, s * .036, .018, .012, black, 10) if False else m.hcyl(x, .018, s * .036, .018, .012, black, 'z', 10)
    m.box(-.035, .065, 0, .08, .01, .06, yellow)
    item('toy_truck')


def cassette():
    m.box(0, .006, 0, .1, .012, .064, '262628')
    m.box(0, .0121, -.008, .084, .0005, .036, white)
    for s in S:
        m.disc(s * .021, .0124, -.008, .009, .0006, black, 10)
    m.box(0, .0121, .022, .06, .0005, .01, pick([pink, sky, lemon]))
    item('cassette')


def snow_globe():
    m.lathe(0, 0, [(0, .05, oak), (.03, .046, oak), (.035, .04, brass)], 14)
    m.ball(0, .075, 0, .085, .085, .085, 'b9d6e8', 12, 7)
    m.cone(0, .035, 0, .02, .05, '2f6b3f', 8)
    m.box(.015, .045, .01, .02, .02, .02, cream)
    item('snow_globe')


ITEM_FUNCS = [wrench, screwdriver, hammer, pliers, tape_measure, handsaw, screw, nail, bolt, nut, washer,
              oil_jug, antifreeze, spray_can, paint_can, trowel, work_gloves, flower_pot, hose_nozzle,
              baseball, bike_helmet, frisbee, fishing_reel, soda_can, greasy_rag, crumpled_paper,
              pizza_box, cardboard_scrap, toy_truck, cassette, snow_globe]


# ═════════════════════════════════════════════════════════════════════════
# THE ROOM: furniture and clutter. Walls, floor and pegboard are built in Godot.
# ═════════════════════════════════════════════════════════════════════════
def workbench():
    """2.4 m bench, back against the wall (wall at z=-0.35), top at 0.9 m."""
    w, d = 2.4, .7
    m.box(0, .88, 0, w, .05, d, plywood)
    m.box(0, .905, d / 2 - .02, w, .012, .04, oak)
    for x in (-w / 2 + .06, w / 2 - .06):
        for z in (-d / 2 + .06, d / 2 - .06):
            m.box(x, .43, z, .08, .86, .08, oak)
    m.box(0, .2, 0, w - .1, .03, d - .1, plywood)
    m.box(0, .75, d / 2 - .06, w - .12, .1, .04, oak)
    # vise on the right end
    m.box(.95, .96, .3, .16, .1, .12, '3b5d8f')
    m.box(.95, .96, .4, .16, .1, .04, '3b5d8f')
    m.tube((.95, .95, .42), (.95, .95, .55), .012, chrome, 6)
    m.tube((.88, .95, .55), (1.02, .95, .55), .008, chrome, 6)
    # a coffee mug ring stain and a cut-up mat
    m.box(-.5, .9055, .05, .6, .002, .4, '3f6b55')
    send('workbench')


def metal_shelf():
    """1.2 x 1.85 x 0.45 steel shelving, 4 levels at 0.12, 0.6, 1.08, 1.56."""
    w, h, d = 1.2, 1.85, .45
    for x in (-w / 2, w / 2):
        for z in (-d / 2, d / 2):
            m.box(x, h / 2, z, .035, h, .035, gunmetal)
    for y in (.12, .6, 1.08, 1.56):
        m.box(0, y, 0, w, .025, d, steel)
        m.box(0, y - .02, d / 2, w, .03, .015, gunmetal)
        m.box(0, y - .02, -d / 2, w, .03, .015, gunmetal)
    send('metal_shelf')


def tool_chest():
    """Red rolling tool chest, 0.7 wide, 1.05 tall."""
    m.box(0, .55, 0, .7, .9, .46, red)
    for i in range(6):
        y = .2 + i * .14
        m.box(0, y, .232, .64, .11, .01, tint(red, 1.12))
        m.box(0, y + .03, .24, .4, .014, .015, chrome)
    m.box(0, 1.02, 0, .72, .04, .48, black)
    for x in (-.28, .28):
        for z in (-.18, .18):
            m.disc(x, .05, z, .045, .03, black, 10)
    m.tube((-.38, .9, -.1), (-.38, .9, .1), .012, chrome, 6)
    send('tool_chest')


def parts_organizer():
    """Five wide clear drawers for screws, nails, bolts, nuts, washers. 0.9 wide, 0.75 tall.
    Drawer fronts are separate (organizer_drawer) so Godot can show what's inside."""
    m.box(0, .375, -.12, .9, .75, .02, '3a5f8a')
    for x in (-.45, .45):
        m.box(x, .375, 0, .02, .75, .26, '3a5f8a')
    for i in range(6):
        m.box(0, .01 + i * .146, 0, .9, .02, .26, '3a5f8a')
    send('parts_organizer')


def organizer_drawer():
    """One clear drawer front (0.86 x 0.12) with a pull; label strip area on the right."""
    m.box(0, 0, 0, .86, .12, .012, 'c9d8e6')
    m.box(0, -.02, .012, .12, .018, .016, gunmetal)
    send('organizer_drawer')


def trash_can():
    """Big grey rolling bin, 0.6 x 1.05."""
    m.lathe(0, 0, [(0, .25, '5a5e63'), (.95, .3, '6a6e73'), (.98, .31, '50545a')], 4)
    m.verts = [(x, y, z) for x, y, z in m.verts]
    m.box(0, 1.0, 0, .64, .04, .64, '50545a')
    m.box(0, 1.03, .29, .5, .03, .06, '50545a')
    for s in S:
        m.hcyl(s * .26, .07, -.28, .07, .05, black, 'x', 10)
    m.tube((-.25, .95, -.33), (.25, .95, -.33), .02, '50545a', 6)
    m.letters(0, .6, .315, 'TRASH', .025, white)
    send('trash_can')


def keep_box():
    """Open cardboard box, 0.6 x 0.45 x 0.4, with KEEP written in marker."""
    w, h, d = .6, .4, .45
    m.box(0, .01, 0, w, .02, d, tint(cardboard, .8))
    for s in S:
        m.box(s * w / 2, h / 2, 0, .012, h, d, cardboard)
        m.box(0, h / 2, s * d / 2, w, h, .012, cardboard)
        m.prism([(s * w / 2, -d / 2), (s * (w / 2 + .14), -d / 2), (s * (w / 2 + .14), d / 2), (s * w / 2, d / 2)], h - .006, h + .006, kraft)
    m.letters(0, h * .55, d / 2 + .008, 'KEEP', .022, black)
    send('keep_box')


def tote():
    """Plastic storage tote with a lid leaning on its side, 0.6 x 0.35 x 0.4."""
    m.lathe(0, 0, [(0, .26, '3c6a8f'), (.34, .3, '4a7ca3'), (.35, .31, '3c6a8f')], 4)
    m.box(0, .36, .02, .66, .02, .46, '2e5576')
    send('tote')


def yard_rack():
    """Wall rail with hooks, 1.6 wide, at 1.6 m, plus a rake and shovel hanging on it."""
    m.box(0, 1.6, 0, 1.6, .08, .03, gunmetal)
    for i in range(6):
        x = -.7 + i * .28
        m.tube((x, 1.6, .015), (x, 1.66, .12), .008, steel, 6)
    # rake
    m.tube((-.55, .2, .08), (-.55, 1.68, .1), .013, wood, 6)
    m.box(-.55, .12, .08, .42, .04, .03, green)
    for i in range(10):
        m.tube((-.74 + i * .042, .1, .08), (-.74 + i * .042, .0, .12), .004, green, 4)
    # shovel
    m.tube((-.2, .3, .08), (-.2, 1.68, .1), .015, wood, 6)
    m.prism([(-.32, .08), (-.08, .08), (-.06, .08), (-.08, .08)], 0, 0, steel)
    m.poly([(-.33, 0), (-.07, 0), (-.08, .32), (-.32, .32)], .08, steel, .01)
    m.box(-.2, .34, .08, .07, .05, .04, steel)
    send('yard_rack')


def fluorescent():
    """1.25 m shop light; the tubes are a separate glow mesh."""
    m.box(0, 0, 0, 1.25, .05, .18, white)
    with m.lit():
        for s in S:
            m.hcyl(0, -.035, s * .04, .016, 1.18, 'fffbea', 'x', 8)
    send('fluorescent')


def bulb():
    m.cyl(0, -.08, 0, .03, .08, black, 8)
    with m.lit():
        m.ball(0, -.12, 0, .07, .08, .07, 'fff1c8', 10, 5)
    send('bulb')


def boxes(n):
    """A stack of closed cardboard boxes, a bit crushed. Variants 0..2."""
    sizes = [[(.6, .4, .45), (.5, .35, .4), (.45, .3, .35)],
             [(.7, .45, .5), (.4, .35, .4)],
             [(.5, .5, .5), (.55, .3, .45), (.3, .25, .3), (.35, .2, .3)]][n]
    y = 0
    for i, (w, h, d) in enumerate(sizes):
        x, z, yaw = rnd(-.05, .05), rnd(-.05, .05), rnd(-.25, .25)
        c = pick([cardboard, kraft, tint(cardboard, .9)])
        m.prism(m.rect_pts(x, z, w, d, yaw), y, y + h, c)
        tx = m.rect_pts(x, z, w * .98, .06, yaw)
        m.prism(tx, y + h, y + h + .002, tape)
        if i == 0 and n == 1:
            m.letters(x, y + h * .5, z + d / 2 + .005, 'XMAS', .02, red)
        if i == 0 and n == 2:
            m.letters(x, y + h * .6, z + d / 2 + .005, 'HELEN', .018, black)
            m.letters(x, y + h * .3, z + d / 2 + .005, 'KITCHEN', .014, black)
        y += h
    send('boxes_%d' % n)


def boxes_all():
    for n in range(3):
        boxes(n)


def tires():
    for i in range(3):
        y = .11 + i * .21
        m.ring_xz(rnd(-.03, .03), y, rnd(-.03, .03), .27, .1, rubber, 18, 8)
    send('tires')


def lawn_mower():
    m.rounded(0, .2, 0, .55, .22, .6, red, .3)
    m.cyl(0, .31, -.05, .12, .14, black, 12)
    m.cyl(0, .45, -.05, .1, .05, '3b3b3b', 12)
    for x in (-.26, .26):
        for z in (-.24, .24):
            m.hcyl(x, .1, z, .1, .05, black, 'x', 12)
    for s in S:
        m.tube((s * .2, .25, .28), (s * .22, .95, .7), .014, steel, 6)
    m.tube((-.22, .95, .7), (.22, .95, .7), .016, black, 6)
    m.rounded(0, .35, .45, .3, .25, .2, '2b2b2b', .4)  # grass bag
    send('lawn_mower')


def kid_bike():
    """Alice's old bike: purple, streamers, training wheels off."""
    for x in (-.3, .3):
        m.ring_xy(x, .22, 0, .2, .018, rubber, 18, 5)
        m.disc(x, .22, 0, .025, .04, steel, 8) if False else m.hcyl(x, .22, 0, .025, .04, steel, 'z', 8)
        for k in range(8):
            a = k * tau / 8
            m.tube((x, .22, 0), (x + cos(a) * .19, .22 + sin(a) * .19, 0), .002, steel, 3)
    m.tube((-.3, .22, 0), (-.05, .48, 0), .018, purple, 6)
    m.tube((-.05, .48, 0), (.25, .5, 0), .018, purple, 6)
    m.tube((-.05, .48, 0), (.02, .22, 0), .018, purple, 6)
    m.tube((.02, .22, 0), (.3, .22, 0), .016, purple, 6)
    m.tube((.25, .5, 0), (.3, .22, 0), .016, purple, 6)
    m.tube((.25, .5, 0), (.22, .68, 0), .014, chrome, 6)
    m.tube((.22, .68, -.2), (.22, .68, .2), .012, chrome, 6)
    for s in S:
        m.tube((.22, .68, s * .2), (.22, .68, s * .25), .016, white, 6)
        for k in range(3):
            m.tube((.22, .68, s * .25), (.15 - k * .03, .5, s * (.27 + k * .02)), .004, pick([pink, sky, lemon]), 3)
    m.tube((-.05, .48, 0), (-.08, .62, 0), .012, chrome, 6)
    m.rounded(-.08, .64, 0, .2, .05, .1, black, .4)
    send('kid_bike')


def step_ladder():
    for s in S:
        m.tube((s * .2, 0, .2), (s * .16, 1.5, 0), .02, 'c9ced4', 4)
        m.tube((s * .2, 0, -.35), (s * .16, 1.5, 0), .02, 'c9ced4', 4)
    for i in range(4):
        y = .3 + i * .33
        t = y / 1.5
        m.box(0, y, .2 - .2 * t, .36 - .08 * t, .025, .1, steel)
    m.box(0, 1.52, 0, .38, .04, .18, orange)
    send('step_ladder')


def cord_coil():
    for i in range(5):
        m.ring_xz(rnd(-.02, .02), .012 + i * .012, rnd(-.02, .02), .14 + rnd(-.01, .01), .008, orange, 16, 4)
    m.box(.16, .02, .05, .05, .03, .03, black)
    send('cord_coil')


def water_heater():
    m.cyl(0, 0, 0, .28, 1.45, white, 18)
    m.cyl(0, 1.45, 0, .27, .05, cream, 18)
    m.tube((-.08, 1.5, 0), (-.08, 2.3, 0), .02, copper, 6)
    m.tube((.08, 1.5, 0), (.08, 2.3, 0), .02, copper, 6)
    m.box(0, .3, .28, .14, .12, .04, gunmetal)
    m.box(0, .9, .281, .2, .14, .003, yellow)
    send('water_heater')


def old_fridge():
    m.rounded(0, .85, 0, .7, 1.7, .7, 'e6e0cf', .12)
    m.box(0, 1.15, .352, .66, .005, .002, '9e988a')
    for y in (1.3, .5):
        m.box(.28, y, .37, .03, .3, .04, chrome)
    # magnets and a kid drawing
    for i in range(5):
        m.box(rnd(-.25, .2), rnd(.6, 1.6), .356, .04, .04, .01, pick([red, yellow, blue, green]))
    m.box(-.1, 1.4, .357, .22, .28, .002, white)
    m.box(-.1, 1.4, .358, .16, .03, .001, pink)
    send('old_fridge')


def shop_vac():
    m.cyl(0, 0, 0, .2, .45, yellow, 14)
    m.cyl(0, .45, 0, .21, .12, black, 14)
    m.tube((.15, .5, 0), (.4, .6, .2), .03, black, 8)
    m.tube((.4, .6, .2), (.5, .05, .4), .03, black, 8)
    for a in range(4):
        m.disc(cos(a * pi / 2) * .17, .03, sin(a * pi / 2) * .17, .03, .03, black, 6)
    send('shop_vac')


def broom():
    m.tube((0, .2, 0), (0, 1.45, -.02), .013, yellow, 6)
    m.prism([(-.15, -.04), (.15, -.04), (.15, .04), (-.15, .04)], .12, .2, red)
    for i in range(14):
        m.box(-.14 + i * .021, .06, 0, .02, .12, .07, '6d5a3a')
    send('broom')


def cooler():
    m.box(0, .19, 0, .6, .36, .38, blue)
    m.box(0, .39, 0, .62, .05, .4, white)
    m.tube((-.25, .43, 0), (.25, .43, 0), .012, white, 6)
    send('cooler')


def soil_bags():
    for i, (x, z, yaw) in enumerate([(0, 0, .1), (.05, .02, -.2)]):
        y = .08 + i * .15
        m.soft(x, y, z, .7, .15, .45, '5d4a32' if i == 0 else '3e5a2e', .45, 12, 5)
    send('soil_bags')


def paint_stack():
    for i, (x, z) in enumerate([(-.1, 0), (.1, .02), (0, .17), (0, .05)]):
        y = 0 if i < 3 else .19
        m.cyl(x, y, z, .085, .19, chrome, 14)
        m.cyl(x, y + .055, z, .0858, .1, pick([sky, pink, lemon, '7aa07a', white]), 14)
        m.tube((x - .06, y + .195, z + .06), (x - .06, y + .12, z + .084), .005, pick([sky, pink, lemon]), 4)
    send('paint_stack')


def house_door():
    """The steel door into the house: 0.9 x 2.05, a step in front, deadbolt."""
    m.box(0, 1.025, 0, .9, 2.05, .05, 'd7d2c5')
    m.frame(0, 1.06, .03, 1.02, 2.12, .06, .06, '8a8478')
    for y in (.5, 1.4):
        m.box(0, y, .028, .7, .7, .004, tint('d7d2c5', .95))
    m.disc(.36, 1.0, .05, .03, .04, brass, 10) if False else m.hcyl(.36, 1.0, .05, .03, .04, brass, 'z', 10)
    m.hcyl(.36, 1.15, .045, .025, .03, brass, 'z', 10)
    m.box(0, .08, .35, 1.1, .16, .6, concrete)
    send('house_door')


def house_door_inner():
    """The same door from the living-room side: no step, a dark wood frame to match the house."""
    m.box(0, 1.025, 0, .9, 2.05, .05, 'd7d2c5')
    m.frame(0, 1.06, .03, 1.02, 2.12, .06, .06, '3b2228')
    for y in (.5, 1.4):
        m.box(0, y, .028, .7, .7, .004, tint('d7d2c5', .95))
    m.hcyl(-.36, 1.0, .05, .03, .04, brass, 'z', 10)
    m.hcyl(-.36, 1.15, .045, .025, .03, brass, 'z', 10)
    send('house_door_inner')


def big_door_inside():
    """The sectional garage door from inside: 2.9 x 2.3, four panels, track, opener rail."""
    w, h = 2.9, 2.3
    for i in range(4):
        y = .29 + i * .575
        m.box(0, y, 0, w, .56, .04, 'ddd8cc')
        m.box(0, y - .28, .02, w, .02, .01, 'b8b2a6')
        for k in range(4):
            m.box(-1.05 + k * .7, y, .022, .6, .42, .006, tint('ddd8cc', 1.04))
    for s in S:
        m.box(s * (w / 2 + .06), h / 2, .05, .06, h + .1, .08, gunmetal)
        m.tube((s * (w / 2 + .06), h + .05, .05), (s * (w / 2 + .06), h + .3, -1.6), .03, gunmetal, 4)
    m.box(0, .02, .02, w, .04, .05, rubber)
    m.box(0, 1.0, .03, .3, .04, .03, black)  # handle
    send('big_door_inside')


def junk_bags():
    """Three black garbage bags slumped together, tied off."""
    for x, z, w, h in [(0, 0, .55, .5), (.42, .12, .45, .42), (.18, -.32, .5, .38)]:
        m.soft(x, h / 2, z, w, h, w * .9, '1d1c20', .55, 12, 6)
        m.cone(x, h * .96, z, .05, .1, '1d1c20', 6)
        m.tube((x - .04, h + .08, z), (x + .05, h + .12, z + .02), .012, yellow, 4)
    send('junk_bags')


def open_box():
    """A cardboard box tipped on its side, flaps open, with crumpled paper spilling out."""
    w, h, d = .55, .4, .45
    m.box(0, .006, 0, w, .012, d, cardboard)                 # side it lies on
    m.box(0, h - .006, 0, w, .012, d, cardboard)
    m.box(0, h / 2, -d / 2, w, h, .012, tint(cardboard, .85))
    for s_ in S:
        m.box(s_ * w / 2, h / 2, 0, .012, h, d, cardboard)
    m.prism([(-w / 2, d / 2), (w / 2, d / 2), (w / 2 + .05, d / 2 + .25), (-w / 2 - .02, d / 2 + .22)], 0, .008, kraft)
    for i in range(8):
        m.soft(rnd(-.2, .2), rnd(.04, .1), d / 2 + rnd(-.05, .3), .09, .07, .08, paper, .9, 7, 4)
    m.letters(0, h * .55, -d / 2 - .007, 'MISC', .02, black) if False else None
    send('open_box')


def newspapers():
    y = 0
    for i in range(9):
        t = rnd(.02, .035)
        m.prism(m.rect_pts(rnd(-.02, .02), rnd(-.02, .02), .4, .3, rnd(-.15, .15)), y, y + t, pick(['ddd6c4', 'e6dfcd', 'cfc7b2']))
        y += t
    m.tube((-.2, y * .5, 0), (.2, y * .5, 0), .006, 'b09868', 4)
    send('newspapers')


def lumber():
    """Offcuts of 2x4 leaning in a corner."""
    for i in range(7):
        x = -.25 + i * .08 + rnd(-.02, .02)
        top = rnd(1.1, 2.1)
        m.tube((x, 0, .25), (x + rnd(-.05, .05), top, -.05), .035, pick([plywood, 'd8b483', 'b98d58']), 4)
    send('lumber')


def bucket():
    m.lathe(0, 0, [(0, .13, orange), (.36, .16, orange), (.37, .165, tint(orange, .85))], 14)
    m.tube((-.16, .34, 0), (0, .48, 0), .005, steel, 4)
    m.tube((0, .48, 0), (.16, .34, 0), .005, steel, 4)
    m.cyl(0, .02, 0, .125, .2, '3a3a36', 14)
    send('bucket')


ROOM_FUNCS = [junk_bags, open_box, newspapers, lumber, bucket, workbench, metal_shelf, tool_chest, parts_organizer, organizer_drawer, trash_can, keep_box, tote,
              yard_rack, fluorescent, bulb, boxes_all, tires, lawn_mower, kid_bike, step_ladder, cord_coil,
              water_heater, old_fridge, shop_vac, broom, cooler, soil_bags, paint_stack, house_door, house_door_inner, big_door_inside]


# ═════════════════════════════════════════════════════════════════════════
# STORY PROPS for the fantasy rooms
# ═════════════════════════════════════════════════════════════════════════
def med_cabinet():
    """Bathroom medicine cabinet, 0.6 x 0.76 x 0.14, back on the wall (z=0 is the wall).
    The mirrored door is separate (med_cabinet_door), hinged on its left edge."""
    w, h, d = .6, .76, .14
    m.box(0, h / 2, d / 2 - .07 + .07 / 2, w, h, .01, 'cfcac0')
    for s in S:
        m.box(s * (w / 2 - .01), h / 2, d / 2, .02, h, d, 'e8e3d6')
        m.box(0, s * (h / 2 - .01) + h / 2, d / 2, w, .02, d, 'e8e3d6')
    for y in (.27, .52):
        m.box(0, y, d / 2, w - .04, .012, d - .01, 'f4f0e6')
    # what else is in there: cotton balls jar, toothpaste, a comb
    m.cyl(-.18, .015 + .27, .06, .035, .1, 'dfeef5', 10)
    m.box(.17, .3, .06, .14, .035, .035, white)
    m.box(.17, .3, .078, .1, .02, .001, blue)
    m.box(-.15, .54, .05, .16, .012, .02, black)
    m.cyl(.15, .529, .06, .03, .11, '7eb6a8', 10)
    send('med_cabinet', STORY)


def med_cabinet_door():
    """Door frame only; Godot puts a mirror pane in it. Hinge at x=0, door spans +x."""
    w, h = .6, .76
    m.frame(w / 2, h / 2, .005, w, h, .02, .035, 'e8e3d6')
    m.box(w - .03, h / 2, .02, .015, .08, .015, chrome)
    send('med_cabinet_door', STORY)


def pill_bottle():
    m.cyl(0, 0, 0, .021, .07, 'd2701a', 12)
    m.cyl(0, .07, 0, .024, .022, white, 12)
    m.cyl(0, .015, 0, .0213, .045, 'f8f6ee', 12)
    m.box(0, .04, .0215, .03, .006, .001, '24488a')
    send('pill_bottle', STORY)


def brass_key():
    """A small brass key lying flat, with a paper tag on a string."""
    m.ring_xz(-.03, .004, 0, .014, .004, brass, 14, 4)
    m.tube((-.016, .004, 0), (.045, .004, 0), .0035, brass, 6)
    m.prism([(.025, 0), (.03, 0), (.03, .012), (.034, .012), (.034, .006), (.039, .006), (.039, .012), (.045, .012), (.045, 0)], .001, .007, brass)
    m.tube((-.044, .004, 0), (-.08, .003, .03), .0012, white, 3)
    m.prism([(-.12, .02), (-.08, .02), (-.075, .035), (-.08, .05), (-.12, .05)], 0, .002, cream)
    m.disc(-.083, .0025, .035, .003, .002, kraft, 6)
    send('brass_key', STORY)


def wonderland_book():
    """Red cloth hardback standing upright, spine facing +Z (as it sits on a shelf).
    0.036 thick (X), 0.22 tall, 0.15 deep; a paper bookmark pokes out of the top."""
    cloth, gilt = '9c2230', 'd9ac58'
    for s_ in S:
        m.box(s_ * .0165, .11, 0, .003, .22, .15, cloth)                  # boards
    m.box(0, .11, .074, .036, .22, .004, cloth)                          # spine
    m.box(0, .11, -.003, .03, .212, .142, 'efe4c6')                      # page block
    for y in (.02, .2):
        m.box(0, y, .0765, .037, .008, .002, gilt)
    m.box(0, .13, .0766, .004, .08, .001, gilt)
    m.box(0, .232, -.03, .002, .03, .035, 'f2e8cc')                      # the bookmark
    send('wonderland_book', STORY)


def dead_fish():
    """A pale fish on its side, 0.16 long."""
    m.soft(0, .02, 0, .16, .04, .07, 'b8b0a0', .7, 12, 5)
    m.prism([(-.08, 0), (-.13, -.035), (-.12, 0), (-.13, .035)], .01, .03, '9c9686')
    m.dot(.055, .04, .015, .007, 'e8e8e0')
    m.dot(.057, .041, .019, .003, '3a3a3a')
    send('dead_fish', STORY)


def murky_tank():
    """Corner tank, 1.2 x 1.0 (on a stand), glass and water are added in Godot."""
    w, d = 1.2, .55
    m.box(0, .4, 0, w + .06, .8, d + .06, '3b2c25')
    m.box(0, .82, 0, w + .08, .04, d + .08, '2a1f1a')
    m.frame(0, 1.26, d / 2 + .005, w + .02, .9, .02, .025, '1f1a18')
    m.box(0, 1.73, 0, w + .06, .06, d + .06, '1f1a18')
    m.box(-.3, .87, 0, .2, .05, .3, '4a4a3a')  # rock
    m.soft(.3, .9, -.05, .26, .14, .2, '3a3a2e', .7, 10, 4)
    for i in range(5):
        x = rnd(-.5, .5)
        m.tube((x, .84, rnd(-.15, .15)), (x + rnd(-.1, .1), 1.2 + rnd(0, .3), rnd(-.15, .15)), .01, '3a4a26', 4)
    send('murky_tank', STORY)


def manila_folder():
    """A dirty manila folder lying flat, 0.32 x 0.24, papers sticking out."""
    m.prism([(-.16, -.12), (.16, -.12), (.16, .12), (-.16, .12)], 0, .004, 'c9a768')
    m.prism([(-.15, -.13), (.14, -.125), (.15, .11), (-.15, .11)], .004, .009, 'f2efe4')
    m.prism([(-.16, -.12), (.16, -.12), (.16, .12), (-.03, .12), (-.05, .14), (-.16, .14)], .009, .012, 'd4b373')
    for i in range(4):
        m.soft(rnd(-.12, .12), .0125, rnd(-.09, .09), rnd(.04, .09), .001, rnd(.03, .07), '4a3a22', .9, 8, 2)
    send('manila_folder', STORY)


# ═════════════════════════════════════════════════════════════════════════
# OUTSIDE: Alice's car, the garage door and its keypad, porch light, mailbox
# ═════════════════════════════════════════════════════════════════════════
def car():
    """Alice's old hatchback, nose toward -Z. 1.7 wide, 3.9 long."""
    body = '5f7f8f'
    L, W = 3.9, 1.7
    m.rounded(0, .55, 0, W, .55, L, body, .16)
    m.rounded(0, .95, .3, W * .92, .55, L * .58, body, .22)
    # windows
    for s in S:
        m.box(s * W * .461, 1.0, .3, .005, .3, L * .5, '2a3a48')
    m.box(0, 1.0, -.67, W * .82, .3, .005, '2a3a48')
    m.box(0, 1.0, 1.42, W * .82, .26, .005, '2a3a48')
    # wheels
    for z in (-1.25, 1.25):
        for s in S:
            m.hcyl(s * .82, .32, z, .32, .22, rubber, 'x', 16)
            m.hcyl(s * .9, .32, z, .2, .02, steel, 'x', 12)
    # lights, bumpers, plate
    for s in S:
        m.box(s * .6, .6, -1.96, .3, .12, .02, 'f2eecb')
        m.box(s * .65, .65, 1.96, .25, .14, .02, 'b8282d')
    m.box(0, .38, -1.98, W, .14, .08, rubber)
    m.box(0, .38, 1.98, W, .14, .08, rubber)
    m.box(0, .55, 1.985, .4, .12, .01, white)
    # a bumper sticker and a dent
    m.box(-.45, .4, 2.025, .3, .07, .005, '2b2b2b')
    m.box(-.45, .4, 2.03, .22, .03, .002, pink)
    send('car', STORY)


def garage_door_out():
    """The big door from outside: 2.9 x 2.3, four panels with a window row; separate so it can lift."""
    w, h = 2.9, 2.3
    for i in range(4):
        y = .29 + i * .575
        m.box(0, y, 0, w, .56, .05, 'ece6d8')
        m.box(0, y - .28, .026, w, .02, .01, 'c9c2b2')
        for k in range(4):
            if i == 3:
                m.box(-1.05 + k * .7, y, .027, .6, .32, .006, '202a33')
            else:
                m.box(-1.05 + k * .7, y, .027, .6, .42, .008, 'f4efe3')
    m.box(0, .45, .03, .3, .04, .03, black)
    send('garage_door_out', STORY)


def garage_front():
    """Trim around the big door, a light over it and the house number."""
    w, h = 2.9, 2.3
    m.frame(0, h / 2 + .03, .04, w + .3, h + .2, .08, .15, 'f4efe3')
    m.box(0, h + .45, .06, .4, .16, .1, black)
    with m.lit():
        m.box(0, h + .38, .1, .32, .04, .04, 'fff1c8')
    send('garage_front', STORY)


def keypad():
    """Wall keypad, 0.12 x 0.18, with a flip cover."""
    m.box(0, 0, 0, .12, .18, .03, '3b3f45')
    for r in range(4):
        for c in range(3):
            m.box(-.034 + c * .034, .045 - r * .03, .017, .026, .022, .006, 'c9ced4')
    with m.lit():
        m.box(0, .075, .016, .07, .01, .004, '8ff0c8')
    send('keypad', STORY)


def porch_light():
    m.box(0, 0, 0, .14, .24, .03, black)
    m.box(0, 0, .09, .16, .3, .14, black)
    with m.lit():
        m.box(0, 0, .09, .12, .24, .1, 'ffd48a')
    send('porch_light', STORY)


def mailbox():
    m.tube((0, 0, 0), (0, 1.0, 0), .04, wood, 4)
    m.rounded(0, 1.12, 0, .22, .22, .5, black, .3)
    m.box(.12, 1.2, .1, .02, .15, .04, red)
    send('mailbox', STORY)


def hedge():
    for i in range(9):
        m.soft(-1.6 + i * .4 + rnd(-.05, .05), .45 + rnd(0, .1), rnd(-.06, .06), .6, .9, .7, pick(['2f4a2c', '35532f', '28402a']), .7, 10, 5)
    send('hedge', STORY)


STORY_FUNCS = [med_cabinet, med_cabinet_door, pill_bottle, brass_key, wonderland_book, dead_fish, murky_tank, manila_folder]
OUTSIDE_FUNCS = [car, garage_door_out, garage_front, keypad, porch_light, mailbox, hedge]

if __name__ == '__main__':
    args = sys.argv[1:] or ['items', 'room', 'story', 'outside']
    groups = {'items': ITEM_FUNCS, 'room': ROOM_FUNCS, 'story': STORY_FUNCS, 'outside': OUTSIDE_FUNCS}
    for a in args:
        for f in groups.get(a, [globals().get(a)]):
            f()
