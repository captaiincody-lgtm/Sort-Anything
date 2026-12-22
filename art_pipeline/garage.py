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
    m.prism(m.stadium(0, 0, .172, .010), 0, .009, chrome)
    m.prism(m.stadium(0, 0, .134, .006), .009, .0095, gunmetal)
    m.prism(m.stadium(0, 0, .132, .004), .0095, .010, steel)
    for s in S:
        # forged open end with two tapered jaws
        m.prism([(-.076,0),(-.091,s*.021),(-.108,s*.025),(-.124,s*.016),
                 (-.127,s*.011),(-.101,s*.011),(-.096,0)],0,.012,chrome)
    m.ring_xz(.101,.006,0,.017,.006,chrome,12,6)
    m.ring_xz(.101,.009,0,.013,.0025,gunmetal,6,4)
    for x in (-.063,-.057,.062):
        m.box(x,.0104,0,.002,.001,.009,iron)
    item('wrench')


def screwdriver():
    m.hcyl(-.07,.017,0,.016,.092,red,n=12)
    for i in range(6):
        a = tau*i/6
        m.hcyl(-.071,.017+.013*cos(a),.013*sin(a),.004,.069,rubber,n=6)
    for x,r,w,c in [(-.119,.014,.009,rubber),(-.113,.016,.004,orange),
                    (-.024,.017,.009,black),(-.017,.013,.006,orange),
                    (-.012,.009,.006,iron),(.042,.004,.102,chrome)]:
        m.hcyl(x,.017,0,r,w,c)
    m.box(.099,.017,0,.016,.003,.008,gunmetal)
    m.box(.106,.017,0,.003,.0035,.008,chrome)
    item('screwdriver')


def hammer():
    m.hcyl(.015,.015,0,.012,.232,wood)
    m.hcyl(.096,.015,0,.014,.038,orange)
    m.hcyl(-.092,.015,0,.014,.138,rubber)
    for i in range(11):
        m.hcyl(-.155+.012*i,.015,0,.015,.004,orange if i in (0,10) else iron)
    m.rounded(.124,.015,0,.041,.03,.052,gunmetal)
    m.hcyl(.124,.015,.029,.011,.018,iron,'z')
    m.hcyl(.124,.015,.039,.015,.01,chrome,'z')
    # forked claw
    for y in (.004,.016):
        m.prism([(.104,-.02),(.143,-.02),(.137,-.033),(.11,-.044),(.1,-.044)],y,y+.01,steel)
    m.disc(.124,.031,0,.007,.002,wood,10)
    m.box(.124,.033,0,.002,.002,.012,iron)
    item('hammer')


def pliers():
    for s in S:
        pts = [(-.119,s*.029),(-.084,s*.021),(-.048,s*.022),(-.018,s*.01)]
        for j, (a,b) in enumerate(zip(pts,pts[1:])):
            m.tube((a[0],.01,a[1]),(b[0],.01,b[1]),.01,red if j!=1 else cherry,8)
        m.hcyl(-.12,.01,s*.029,.01,.006,rubber)
        m.hcyl(-.021,.01,s*.012,.01,.005,orange)
        m.prism([(-.019,s*.015),(.009,s*.014),(.062,s*.005),(.062,s*.001),
                 (.035,s*.001),(.023,s*.007),(.014,0),(-.019,s*.004)],.003,.017,steel)
        for j in range(6):
            m.box(.035+j*.0045,.0175,s*.003,.001,.001,.005,gunmetal)
    m.disc(0,.01,0,.014,.018,gunmetal,12)
    m.disc(0,.02,0,.009,.003,chrome,10)
    m.box(0,.022,0,.011,.001,.002,iron)
    item('pliers')


def tape_measure():
    m.rounded(0,.02,0,.079,.04,.074,rubber,.46)
    m.rounded(.002,.022,0,.077,.039,.068,yellow,.46)
    m.disc(0,.042,0,.027,.004,black,20)
    m.ring_xz(0,.044,0,.022,.0015,orange)
    for i in range(5):
        m.box(-.011+i*.0055,.045,0,.003,.001,.018 if i%2==0 else .01,lemon)
    m.box(.055,.017,.026,.058,.002,.016,lemon)
    for i in range(8):
        m.box(.042+i*.005,.0183,.021,.001,.001,.009 if i%2 else .005,iron)
    m.box(.084,.012,.026,.003,.016,.019,chrome)
    item('tape_measure')


def handsaw():
    m.prism([(-.024,-.031),(.30,.009),(.30,.036),(-.024,.036)],.001,.005,steel)
    m.prism([(-.024,.027),(.30,.031),(.30,.036),(-.024,.036)],.005,.0056,chrome)
    for i in range(32):
        x = -.02+i*.01
        m.prism([(x,.035),(x+.002,.044),(x+.01,.035)],.001,.005,gunmetal)
    # walnut D handle with brass rivets
    m.prism([(-.073,-.04),(-.008,-.047),(-.002,.05),(-.061,.046)],0,.022,cherry)
    for s in S:
        m.prism([(-.132,s*.05),(-.059,s*.044),(-.053,s*.024),(-.112,s*.025)],0,.021,oak)
    m.rounded(-.121,.011,0,.023,.022,.089,wood)
    for z in (-.028,0,.028):
        m.disc(-.036,.022,z,.007,.003,brass,10)
        m.box(-.036,.024,z,.009,.001,.0015,oak)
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


def jug(c, label, stripe, title):
    m.rounded(0,.11,0,.16,.22,.094,c,.2)
    m.rounded(-.041,.229,0,.076,.072,.088,c,.4)
    m.rounded(.014,.249,0,.113,.021,.032,c,.35)
    m.rounded(.061,.23,0,.021,.055,.032,c,.35)
    m.cyl(-.047,.255,0,.018,.024,c,12)
    m.cyl(-.047,.275,0,.022,.02,yellow,12)
    for i in range(12):
        m.cyl(-.047+.022*cos(i*tau/12),.277,.022*sin(i*tau/12),.0015,.016,lemon,5)
    for s in S:
        for j in range(3):
            m.box(0,.035+j*.009,.047*s,.119,.004,.003,tint(c,1.3))
        m.box(0,.127,.047*s,.124,.117,.003,label)
        m.box(0,.156,.049*s,.124,.035,.002,stripe)
        m.box(0,.09,.049*s,.124,.013,.002,stripe)
        for j in range(6):
            m.box(.006,.108+.004*j,.049*s,.084,.002,.002,iron)
    m.letters(0,.156,.051,title,.005,white)
    item('oil_jug' if title=='OIL' else 'antifreeze')


def oil_jug():
    jug('222329',yellow,cherry,'OIL')


def antifreeze():
    jug('327759',paper,navy,'ICE')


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
    m.box(0,.019,0,.34,.038,.34,kraft)
    m.box(0,.035,0,.345,.011,.345,paper)
    m.box(0,.04,0,.309,.002,.31,cherry)
    m.box(0,.041,0,.293,.002,.293,'e4c994')
    m.disc(0,.043,0,.108,.002,cherry,24)
    m.disc(0,.0445,0,.095,.001,lemon,24)
    for i in range(9):
        m.disc(.072*cos(i*tau/9),.0456,.072*sin(i*tau/9),.012,.001,cherry,8)
    m.disc(0,.046,0,.026,.002,orange,12)
    for j in range(12):
        for s in S:
            m.box(-.131+j*.024,.042,s*.13,.012,.003,.012,cherry)
    for x in (-.128,.128):
        m.hcyl(x,.019,.17,.008,.002,oak,'z',8)
    m.soft(.08,.047,-.072,.068,.002,.05,'ae683b',.9,8,2)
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
    # Laminated butcher block, scraped through the varnish along the front.
    r = Random(52)
    for j in range(10):
        z = -.315 + j*.07
        m.box(0,.869,z,2.4,.072,.069,r.choice([wood,'bc854a','cd9656','b67843']))
        for _ in range(14):
            m.box(r.uniform(-1.,1.),.9054,z+r.uniform(-.031,.031),r.uniform(.03,.35),.0005,.0018,r.choice([plywood,oak]))
    for x in (-1.12,1.12):
        for z in (-.27,.27):
            m.box(x,.424,z,.105,.848,.107,oak)
            m.box(x,.04,z,.117,.08,.117,iron)
            for y in (.184,.79):
                m.box(x,y,z,.111,.086,.115,gunmetal)
                m.hcyl(x,y,z+.06,.013,.009,steel,'z',6)
    m.box(0,.18,0,2.32,.066,.585,wood)
    m.box(0,.176,.294,2.18,.043,.012,oak)
    m.box(0,.717,0,2.11,.223,.56,'533222')
    for j in range(3):
        x = -.7+j*.7
        m.box(x,.724,.282,.68,.18,.045,wood)
        m.box(x,.724,.306,.61,.127,.006,oak)
        for s in S:
            m.hcyl(x+s*.103,.747,.329,.014,.045,iron,'z')
            m.hcyl(x+s*.275,.722,.31,.006,.005,brass,'z',6)
        m.hcyl(x,.747,.352,.012,.23,gunmetal)
        m.box(x,.677,.317,.16,.041,.009,brass)
        m.box(x,.677,.323,.142,.029,.006,paper)
    for _ in range(44):
        m.box(r.uniform(-1.16,1.16),r.uniform(.848,.895),.351,r.uniform(.01,.075),.003,.001,r.choice([oak,plywood]))
    # Cases stored under the bench
    for j,c in enumerate((cherry,olive,navy)):
        x=-.7+j*.69
        m.rounded(x,.348,.02,.62,.27,.43,c,.14)
        m.box(x,.398,.02,.622,.022,.436,black)
        for s in S:
            m.box(x+s*.204,.4,.244,.041,.072,.023,steel)
            m.box(x+s*.204,.411,.26,.026,.027,.009,iron)
            m.hcyl(x+s*.095,.484,.02,.014,.04,iron,'z')
            m.box(x+s*.095,.51,.02,.019,.064,.02,black)
        m.hcyl(x,.539,.02,.016,.224,rubber)
    # Swivel vise, serrated jaw plates, anvil and sliding tommy bar.
    x=.98
    cast='285577'
    m.disc(x,.92,.216,.129,.03,iron,16)
    m.disc(x,.942,.216,.099,.022,cast,16)
    for s in S:
        m.hex_nut(x+s*.111,.935,.216,.013,.012,steel)
    m.rounded(x,.991,.202,.156,.116,.245,cast)
    m.box(x,1.037,.11,.135,.029,.112,gunmetal)
    m.hcyl(x,.988,.355,.039,.23,steel,'z')
    for z,side in ((.286,1),(.413,-1)):
        m.rounded(x,1.034,z,.199,.129,.057,cast)
        m.box(x,1.09,z+side*.029,.192,.036,.015,chrome)
        for j in range(12):
            m.box(x-.085+j*.015,1.1085,z+side*.029,.003,.001,.015,iron)
    m.hcyl(x,.988,.48,.026,.064,iron,'z')
    for s in S:
        m.tube((x,.988,.488),(x+s*.051,.988+s*.093,.488),.008,chrome,8)
        m.ball(x+s*.051,.988+s*.093,.488,.028,.028,.028,gunmetal)
    # grid cutting mat and coffee rings
    m.box(-.5,.906,.05,.601,.001,.401,'215950')
    for j in range(29):
        m.box(-.78+j*.02,.9067,.05,.001,.0003,.36,'66947c')
    for j in range(19):
        m.box(-.5,.9069,-.13+j*.02,.56,.0003,.001,'66947c')
    for i in range(2):
        m.ring_xz(.54+.032*i,.905,.18-.01*i,.05,.0016,oak,28,4)
    # measured brass strip
    m.box(-.14,.879,.353,1.84,.032,.005,brass)
    for j in range(92):
        m.box(-1.05+j*.02,.885,.356,.002,.019 if j%5==0 else .01,.001,oak)
    send('workbench')


def fittings():
    # Fixed garage architecture, in room coordinates. One batch for the painted pieces.
    pine='704934'
    enamel='27514e'
    for j in range(7):
        z=-3.75+j*1.145
        m.box(0,2.935,z,7.2,.13,.094,pine)
        m.box(0,2.87,z,7.2,.013,.116,oak)
        for s in S:
            m.box(3.48*s,2.88,z,.23,.19,.116,iron)
            m.hcyl(3.46*s,2.845,z+.062,.018,.009,steel,'z',6)
    for s in S:
        # wall caps, service conduits and collars
        x=s*3.554
        for y in (2.61,2.68):
            m.hcyl(x,y,0,.018,7.95,gunmetal,'z',8)
            for i in range(8):
                m.hcyl(x,y,i-3.5,.025,.048,steel,'z',8)
        m.box(x,.084,0,.086,.164,8,iron)
        m.box(x,.923,0,.078,.048,8,enamel)
        if s < 0:
            m.box(0,.923,-3.977,7.2,.048,.042,enamel)
        for z in (-3.03,.83,3.24):
            m.box(x,2.642,z,.083,.182,.163,iron)
            m.tube((x,2.6,z),(x,1.239,z),.017,steel,8)
            m.box(x,1.224,z,.075,.154,.113,gunmetal)
            for y in (1.192,1.26):
                m.box(x-s*.04,y,z,.01,.052,.05,cream)
                for k in S:
                    m.box(x-s*.046,y,z+k*.009,.004,.021,.005,black)
        # roller tracks and wall returns
        x=s*1.51
        for y in (2.52,2.585):
            m.box(x,y,2.195,.082,.012,2.99,steel)
            for i in range(8):
                a,b=i*pi/16,(i+1)*pi/16
                rad=y-2.32
                m.tube((x,2.32+rad*sin(a),3.69+rad*cos(a)),(x,2.32+rad*sin(b),3.69+rad*cos(b)),.023,gunmetal,6)
        m.box(x,2.55,2.195,.011,.063,2.99,iron)
        for z in (.83,1.975,3.12):
            m.box(x,2.727,z,.027,.34,.046,iron)
            m.tube((x,2.56,z),(x+s*.31,2.87,z),.015,steel,6)
            for j in range(4):
                m.hcyl(x,2.613+.06*j,z,.009,.029,steel,n=6)
        for y in (.58,1.155,1.73,2.27):
            for xx in (.35,1.34):
                m.box(xx*s,y,3.937,.086,.16,.012,gunmetal)
                m.hcyl(xx*s,y,3.927,.018,.1,steel)
                for k in S:
                    m.hcyl(xx*s,y+k*.057,3.928,.009,.011,steel,'z',6)
            m.box(s*.73,y,3.95,1.45,.032,.021,iron)
        m.hcyl(s*.82,2.44,3.88,.035,1.55,iron)
        for i in range(38):
            m.hcyl(s*(.22+i*.017),2.44,3.88,.061,.011,gunmetal,n=8)
        m.box(s*1.535,2.433,3.928,.15,.201,.123,rust)
    m.box(0,2.537,3.941,.19,.455,.1,iron)
    m.tube((0,2.379,3.856),(0,2.778,3.23),.031,gunmetal,6)
    m.tube((0,2.77,3.22),(0,1.976,3.22),.005,red,6)
    m.hcyl(0,1.97,3.22,.022,.132,red)
    m.box(0,2.66,.7,.46,.093,.512,navy)
    for j in range(9):
        m.box(-.156+j*.039,2.61,.7,.021,.013,.25,iron)
    # peg board rails, brass screw heads, hooks, and battered lower edge
    for x in (-.812,.4,1.612):
        m.box(x,1.7,-3.953,.031,1.36,.065,pine)
    for row in range(4):
        y=2.35-row*1.3/3
        m.box(.4,y,-3.95,2.45,.026,.055,oak)
        for x in (-.802,.4,1.603):
            m.hcyl(x,y,-3.917,.009,.01,brass,'z',8)
        if row==3: continue
        for col in range(2):
            for j in range(12):
                x=-.7025+col*1.2+.095*j
                m.box(x,y-.08,-3.968,.025,.042,.01,gunmetal)
                m.hcyl(x,y-.09,-3.939,.005,.066,steel,'z',6)
                m.tube((x,y-.09,-3.907),(x,y-.066,-3.899),.005,steel,6)
    # forest-green enamel light over the pegboard
    for x in (-.35,1.15):
        m.tube((x,2.96,-3.63),(x,2.566,-3.63),.009,iron,6)
        m.box(x,2.908,-3.63,.072,.17,.25,iron)
    m.box(.4,2.583,-3.63,2.1,.087,.172,enamel)
    m.box(.4,2.534,-3.63,2.225,.065,.291,enamel)
    m.box(.4,2.5,-3.63,2.237,.012,.299,brass)
    with m.lit():
        m.box(.4,2.488,-3.63,2.14,.018,.202,'ffdc94')
    # enameled service station sign
    m.box(.4,2.659,-3.96,1.61,.357,.049,'691f1b')
    m.box(.4,2.659,-3.93,1.573,.32,.018,cream)
    m.box(.4,2.659,-3.919,1.544,.292,.009,cherry)
    for s in S:
        x=.4+s*.66
        m.ring_xy(x,2.66,-3.91,.081,.007,cream)
        for j in range(5):
            a=tau*j/5
            m.tube((x,2.66,-3.91),(x+.062*sin(a),2.66+.062*cos(a),-3.91),.009,cream,5)
    # Noticeboard between the chest and pegboard
    m.box(-1.06,1.69,-3.963,.364,1.16,.05,pine)
    m.box(-1.06,1.69,-3.929,.338,1.121,.024,'a57446')
    for i in range(4):
        y=2.083-i*.264
        m.box(-1.056,y,-3.911,.268,.22,.008,[paper,lemon,white,cream][i])
        m.hcyl(-1.06,y+.089,-3.899,.011,.021,[red,blue,red,teal][i],'z')
    # Alice's height on the house door jamb
    m.box(-3.533,1.163,-2.002,.063,1.48,.179,plywood)
    for i in range(26):
        m.box(-3.5,.57+i*.05,-2.075,.003,.003,.031 if i%5==0 else .018,oak)
    for y in (1.03,1.19,1.34,1.52,1.663):
        m.box(-3.497,y,-2.011,.005,.006,.144,navy)
    # hooked hose, brass valve & vent
    for i in range(5):
        m.ring_xy(2.454,1.57,3.918-.036*i,.38-i*.015,.018,'32665a',32,6)
    m.box(2.454,1.945,3.83,.105,.068,.328,iron)
    m.tube((2.092,1.56,3.755),(2.16,.844,3.751),.018,enamel,8)
    m.tube((2.16,.85,3.751),(2.171,.74,3.751),.025,brass,8)
    m.box(-2.41,2.387,3.951,.948,.44,.07,iron)
    for i in range(8):
        m.box(-2.41,2.21+i*.05,3.906,.89,.019,.07,steel)
    # Three stenciled headers on the steel shelving, viewed from the aisle.
    for z,c in ((-2.7,cherry),(-1.35,navy),(0.,enamel)):
        m.box(3.311,1.906,z,.417,.032,1.223,gunmetal)
        for end in S:
            m.box(3.33,1.866,z+end*.6,.453,.073,.038,iron)
        m.box(3.094,1.868,z,.032,.156,1.227,c)
        for dy in (-.064,.064):
            m.box(3.076,1.868+dy,z,.005,.006,1.176,cream)
        for end in S:
            m.box(3.073,1.867,z+end*.551,.006,.047,.054,brass)
    # A few old license plates pinned up over the roll-up door
    for i in range(6):
        x=-1.1+i*.44
        m.box(x,2.713,3.954,.361,.164,.028,[navy,cream,green,cream,cherry,navy][i])
        for dx in S:
            for dy in S:
                m.hcyl(x+dx*.143,2.713+dy*.057,3.938,.007,.009,steel,'z',6)
    send('fittings')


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
    for x in (-.6,.6):
        for i in range(19):
            m.box(x,.072+i*.094,.244,.013,.028,.003,black)
        for y in (.12,.6,1.08,1.56):
            m.hcyl(x,y,.25,.012,.009,chrome,'z',6)
        m.tube((x,.135,-.223),(-x,1.56,-.223),.012,iron,5)
    for y in (.12,.6,1.08,1.56):
        m.box(0,y-.021,.236,.378,.06,.015,iron)
        m.box(0,y-.021,.246,.353,.051,.005,paper)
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
        if i == 0:
            yaw = 0.0
        c = pick([cardboard, kraft, tint(cardboard, .9)])
        m.prism(m.rect_pts(x, z, w, d, yaw), y, y + h, c)
        tx = m.rect_pts(x, z, w * .98, .06, yaw)
        m.prism(tx, y + h, y + h + .002, tape)
        if i == 0:
            m.box(x,y+h*.5,z+d/2+.001,.049,h,.002,tape)
            m.box(x,y+h*.54,z+d/2+.003,.359,h*.58,.003,cream)
            if n == 0:
                m.letters(x,y+h*.54,z+d/2+.006,'ALICE',.015,navy)
        if i == 0 and n == 1:
            m.letters(x, y + h * .5, z + d / 2 + .005, 'XMAS', .02, red)
        if i == 0 and n == 2:
            m.letters(x, y + h * .6, z + d / 2 + .005, 'HELEN', .018, black)
            m.letters(x, y + h * .3, z + d / 2 + .005, 'KITCHEN', .012, black)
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
    # child's drawing of the house at dusk, held by a star magnet
    for a,b,c in [((-.18,1.31),(-.012,1.31),green),
                  ((-.16,1.31),(-.16,1.406),blue),((-.16,1.41),(-.055,1.41),blue),
                  ((-.055,1.41),(-.055,1.31),blue),((-.18,1.4),(-.115,1.47),red),
                  ((-.115,1.47),(-.035,1.4),red),((-.125,1.312),(-.125,1.368),pink),
                  ((-.125,1.368),(-.097,1.368),pink),((-.097,1.368),(-.097,1.313),pink)]:
        m.tube((*a,.36),(*b,.36),.003,c,5)
    m.hcyl(-.034,1.478,.36,.021,.006,yellow,'z')
    m.hcyl(-.11,1.522,.365,.017,.014,cherry,'z')
    m.letters(-.097,1.282,.361,'ALICE',.005,blue)
    for i in range(10):
        m.box(0,.046+.009*i,.346,.58,.005,.019,iron)
    m.box(.14,1.455,.359,.132,.064,.012,'1f363a')
    m.letters(.14,1.455,.367,'LAKE',.006,lemon)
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


ROOM_FUNCS = [junk_bags, open_box, newspapers, lumber, bucket, fittings, workbench, metal_shelf, tool_chest, parts_organizer, organizer_drawer, trash_can, keep_box, tote,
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
    """Dad's hand-me-down three-door. The same model at both ends of the drive."""
    paint, light, shade = '466985', '6389a5', '2e475d'
    trim, glass, sill = '212636', '172539', '8498a4'
    # Cross-sections from grille to tailgate. Pinch in the roof and both bumpers.
    sections = [
        (-1.91,.72,.64),(-1.83,.807,.744),(-1.57,.851,.795),
        (-.97,.858,.841),(-.87,.855,.867),(-.34,.846,1.356),
        (-.19,.842,1.405),(.22,.842,1.42),(1.157,.838,1.403),
        (1.34,.83,1.362),(1.716,.815,.923),(1.82,.793,.83),(1.845,.758,.63)]
    rings=[]
    for z,w,h in sections:
        inset=max(0,h-.85)*.23
        side=[(w-.075,.243),(w,.37),(w,min(h-.09,.789)),(w-.029,min(h-.065,.85)),
              (w-.032-inset,h-.061),(w-.103-inset,h-.009),(0,h)]
        rings.append([(x,y,z) for x,y in side]+[(-x,y,z) for x,y in side[-2::-1]])
    for k,(a,b) in enumerate(zip(rings,rings[1:])):
        for j in range(len(a)-1):
            c=[shade,paint,light,paint,light,light][min(j,11-j)]
            if k in (4,9) and 4<=j<=7:
                c=glass
            m.face([a[j],a[j+1],b[j+1],b[j]],c)
    m.face(rings[0],paint)
    m.face(rings[-1][::-1],paint)
    m.box(0,.261,0,1.458,.102,3.56,trim)
    for s in S:
        def pane(points,c,offset=0):
            m.face([(s*(.819-(y-.85)*.224+offset),y,z) for z,y in points],c)
        pane([(-.856,.86),(-.305,1.353),(1.286,1.353),(1.674,.86)],trim,.005)
        for pts in [[(-.772,.886),(-.274,1.321),(.464,1.321),(.464,.886)],
                    [(.55,.89),(.55,1.316),(1.236,1.316),(1.567,.89)]]:
            pane(pts,glass,.013)
        for z in [-.22,.74,.835]:
            pane([(z-.24,.896),(z,1.311),(z+.066,1.311),(z-.174,.896)],'293c52',.017)
        # Bright reveal strips around the roll-down window and the rear quarter glass.
        for z0,y0,z1,y1 in [(-.81,.868,-.294,1.339),(-.294,1.339,1.27,1.339),
                            (1.27,1.339,1.614,.862),(.509,.865,.509,1.336)]:
            m.tube((s*(.846-(y0-.85)*.224),y0,z0),(s*(.846-(y1-.85)*.224),y1,z1),
                   .016 if z0!=.509 else .032,sill if z0!=.509 else shade,6)
        m.box(s*.815,.852,.408,.029,.035,2.477,trim)
        m.box(s*.844,.82,.367,.016,.018,2.65,sill)
        m.box(s*.852,.494,0,.019,.065,1.704,trim)
        m.box(s*.865,.514,0,.007,.009,1.694,sill)
        for z in (-.787,.52):
            m.box(s*.849,.555,z,.018,.55,.011,shade)
        m.rounded(s*.859,.744,.348,.034,.053,.187,trim)
        m.box(s*.88,.75,.348,.013,.02,.14,steel)
        m.tube((s*.78,.924,-.62),(s*.943,.969,-.671),.03,trim,8)
        m.rounded(s*.962,1.012,-.676,.188,.123,.114,paint,.55)
        m.rounded(s*.962,1.013,-.619,.177,.105,.023,trim,.55)
        m.rounded(s*.962,1.013,-.605,.148,.082,.009,'8799ae',.55)
        m.tube((s*.633,1.397,-.227),(s*.633,1.396,1.253),.011,sill,6)
        for z in (-1.219,1.171):
            m.hcyl(s*.773,.305,z,.305,.221,rubber,n=32)
            m.hcyl(s*.878,.305,z,.267,.027,'191821',n=28)
            m.hcyl(s*.89,.305,z,.194,.027,steel,n=24)
            m.hcyl(s*.905,.305,z,.167,.012,iron,n=24)
            m.hcyl(s*.919,.305,z,.075,.033,sill,n=12)
            for j in range(8):
                a=j*tau/8
                m.tube((s*.914,.305+.061*cos(a),z+.061*sin(a)),
                       (s*.91,.305+.166*cos(a+.15),z+.166*sin(a+.15)),.024,chrome,6)
                if j%2==0:
                    m.hcyl(s*.936,.305+.048*cos(a),z+.048*sin(a),.013,.012,iron,n=6)
            for radius,c,x in ((.317,trim,.858),(.354,light,.854)):
                m.strand([(s*x,.31+radius*sin(j*pi/18),z+radius*cos(j*pi/18)) for j in range(19)],.019,c)
        m.box(s*.633,.65,-1.91,.348,.163,.062,trim)
        m.box(s*.601,.655,-1.944,.247,.121,.022,'ece6cb')
        for i in range(7):
            m.box(s*(.497+.034*i),.654,-1.956,.009,.108,.005,'afa897')
        m.box(s*.77,.646,-1.935,.075,.127,.038,orange)
        m.box(s*.61,.676,1.846,.343,.212,.076,trim)
        for j,c in enumerate(('9b1522','dc2925','f29639')):
            m.box(s*.611,.613+j*.063,1.89,.304,.056,.024,c)
        m.box(s*.492,.608,1.905,.064,.048,.011,white)
        for k in range(8):
            m.box(s*(.471+k*.04),.668,1.904,.005,.172,.004,'8a1c22')
        m.box(0,.373,s*1.89,1.714,.171,.163,trim)
        m.box(0,.415,s*1.974,1.672,.02,.008,sill)
    for i in range(4):
        m.box(0,.548+i*.042,-1.917,.883,.033,.021,trim)
    m.box(0,.615,-1.937,.136,.055,.023,steel)
    for side in S:
        m.tube((side*.707,.87,-.894),(side*.63,1.354,-.356),.023,shade)
        m.tube((side*.645,1.356,1.36),(side*.705,.906,1.778),.026,shade)
        m.tube((side*.677,.78,-1.588),(side*.617,.852,-1.006),.009,shade)
    # Soft sky reflections on the raked windscreen and the tailgate.
    for x,w in ((-.425,.149),(-.241,.038),(.43,.052)):
        m.face([(x,.871,-.885),(x+w,.871,-.885),(x+w+.11,1.331,-.387),
                (x+.11,1.331,-.387)],'293b51')
    for x in (-.344,.259):
        m.tube((x-.215,.911,-.837),(x+.268,.932,-.812),.012,trim,6)
    m.box(0,1.368,1.343,1.37,.064,.176,shade)
    m.box(0,1.348,1.432,.408,.029,.01,red)
    m.tube((0,.904,1.772),(.465,1.057,1.623),.013,rubber)
    m.tube((0,1.398,1.097),(.035,1.714,1.326),.006,iron)
    m.box(0,.627,1.864,.499,.198,.064,trim)
    m.box(0,.627,1.902,.441,.153,.014,'f8e1aa')
    m.box(0,.685,1.912,.441,.023,.005,navy)
    m.letters(0,.608,1.914,'MOTH',.015,navy)
    m.hcyl(-.568,.205,1.835,.047,.158,steel,'z')
    m.hcyl(-.568,.205,1.92,.039,.018,black,'z')
    # Alice's crescent moon and two stars on the hatch glass
    start = len(m.verts)
    m.oval(-.464,1.133,1.568,.082,.082,'fae4aa')
    m.oval(-.429,1.151,1.571,.074,.073,glass)
    m.star(-.342,1.139,1.574,.034,pink)
    m.star(-.42,1.078,1.624,.022,cream)
    # Lay the vinyl directly on the inclined rear glass.
    m.verts[start:] = [(x, -(1.34 + (1.362-y)*.857 + .022 - (nz+1.568)*.14), y)
                       for x,nz,y in m.verts[start:]]
    m.box(.511,.351,1.975,.35,.083,.008,'643353')
    m.letters(.511,.352,1.982,'NIGHT',.011,'ffd2e9')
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
                x = -1.05 + k * .7
                m.frame(x,y,.028,.643,.39,.036,.019,'c4b59a')
                m.box(x,y,.027,.6,.32,.006,'202a33')
                m.box(x,y,.04,.592,.02,.016,cream)
                for side in S:
                    m.box(x+side*.104,y,.04,.018,.322,.016,cream)
            else:
                x = -1.05 + k * .7
                m.frame(x,y,.029,.642,.457,.036,.021,'c9bda9')
                m.frame(x,y,.036,.588,.395,.027,.019,cream)
                m.box(x,y,.028,.539,.344,.01,'e1d8c9')
    for x in (-.114,.114):
        m.hcyl(x,.45,.07,.021,.063,iron,'z')
    m.hcyl(0,.45,.104,.015,.278,iron)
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
