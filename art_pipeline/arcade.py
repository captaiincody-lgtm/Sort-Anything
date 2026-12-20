"""The Arcade Prize Vault (door 5). Vertex-painted prizes and props in the Tide/Hallows kit style.
Run with Blender's Python module:  python3 art_pipeline/arcade.py [prizes|props|<function names>]
After reimporting prizes, run prize_contacts.gd then prize_layout.gd with Godot --headless --script.
Refresh the thumbnails with arcade_icons.gd in a displayed scene. Run tests/prize_gravity.tscn.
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
ice, hot, rose, sun = '83ffff','eb2676','ff80a9','ffed8b'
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
        """Notched ticket on a short cord, with a punch, gold foil star and perforations."""
        s *= .78
        c = CAT[cat]
        self.tube((x*.52,y+.014*s,z*.46),(x-.014*s,y,z),.0016*s,cream,5)
        pts = [(-25,12),(-21,16),(21,16),(25,12),(25,4),(21,0),(25,-4),(25,-12),(21,-16),(-21,-16),(-25,-12),(-25,-4),(-21,0),(-25,4)]
        self.poly([(x+a*.001*s,y+b*.001*s) for a,b in pts],z+.003,c,.004)
        self.oval(x-.016*s,y,z+.0036,.003*s,.003*s,ink,6)
        for i in [-1,0,1]:
            self.box(x-.01*s,y+i*.01*s,z+.0037,.002*s,.006*s,.001,cream)
        self.wedge_star(x+.006*s,y,z+.004,.010*s,cream,.0008)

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
                              export_animations=False, **({'export_vertex_color':'ACTIVE'} if bpy.app.version >= (4, 1, 0) else {}))
    bpy.data.objects.remove(obj)
    print('ASSET', name, len(me.polygons))


m = Arcade()


def send(name, folder=OUT):
    global m
    m.ship(name, folder)
    m = Arcade()


def prize(name):
    # Always seat the finished mesh on its shelf, including bevels and feet.
    low = min(v[2] for v in m.verts)
    m.verts[:] = [(x,y,z-low) for x,y,z in m.verts]
    send(name, OUT / 'prizes')


# ════════════════════════════════════════════════════════════════════════
# PRIZES: six categories, five each, plus three claw-machine jackpots.
# Every prize sits on y=0, faces +Z and wears its category's ticket tag.
# ════════════════════════════════════════════════════════════════════════

# ── PLUSH ───────────────────────────────────────────────────────────────
# Soft toys. Layered felt appliques, little embroidered mouths and contrasting paw pads.
def bead(x,y,z,r,c):
    m.oval(x,y,z,r,r,c,9,.002)
    m.oval(x-r*.25,y+r*.32,z+.0006,r*.29,r*.29,white,6)

def eyes(gap,y,z,r=.011):
    for s in S:
        bead(s*gap,y,z,r,ink)
        m.oval(s*gap,y-r*.47,z+.0007,r*.53,r*.19,'825266',6)
        m.oval(s*(gap+.009),y-.018,z-.001,.009,.0045,'ff8b9e',8)

def bow(x,y,z,w,c):
    for s in S:
        m.poly([(x,y),(x+w*s,y+w*.49),(x+w*s*.89,y-w*.5)],z,c,.006)
        m.tube((x+s*w*.44,y-.001,z+.001),(x+s*w*.81,y+w*.166,z+.001),w*.048,blush,4)
    m.dot(x,y,z+.003,w*.26,gold)

def plush(fur,inner,rabbit):
    m.ball(0,.083,0,.137,.141,.117,fur,10,6)
    m.ball(0,.081,.044,.094,.102,.041,inner)
    m.ball(0,.187,.006,.162,.136,.131,fur,12,7,.83)
    for s in S:
        if rabbit:
            m.ball(s*.042,.278,0,.054,.159 if s<0 else .14,.036,fur,9,6)
            m.ball(s*.042,.281,.014,.029,.115 if s<0 else .096,.014,'ef89ac')
            if s>0:
                m.ball(.058,.329,.014,.056,.052,.048,fur)
                m.wedge_star(.055,.33,.041,.017,gold,.005)
        else:
            m.ball(s*.066,.239,0,.063,.069,.045,fur)
            m.ball(s*.066,.24,.017,.044,.044,.019,inner)
            m.ball(s*.066,.24,.026,.029,.028,.009,'b56960')
        m.ball(s*.072,.092,.016,.051,.082,.059,fur)
        m.ball(s*.047,.033,.042,.072,.069,.091,fur)
        m.oval(s*.047,.031,.089,.018,.014,inner,10,.006)
        for j in range(-1,2):
            m.oval(s*.047+j*.011,.048-.003*abs(j),.085,.004,.005,inner,6,.004)
    m.ball(0,.178,.066,.063,.046,.025,inner)
    eyes(.036,.199,.07,.011)
    m.heart(0,.186,.081,.009,'cf4979' if rabbit else '492037',.004)
    for s in S:
        m.strand([(0,.181,.081),(s*.006,.173,.08),(s*.014,.176,.079)],.0014,ink)
    bow(0,.126,.066,.035,'8043bd' if rabbit else cherry)
    m.heart(-.008,.083,.068,.014,'f37698' if rabbit else cherry,.005)
    for j in range(4):
        m.tube((-.014+j*.008,.237,.059),(-.011+j*.008,.232,.062),.0012,'c89591',4)
    m.ball(0,.068,-.059,.06,.058,.055,inner)
    m.tag(.074,.117,.049,'plush')
    prize('prize_bunny' if rabbit else 'prize_teddy')

def teddy():
    plush('ae5934','ffd39c',False)

def bunny():
    plush('ffebf9','fffadc',True)

def frog():
    g='47be80'
    m.ball(0,.076,0,.204,.137,.167,g,12,6,.82)
    m.ball(0,.058,.054,.153,.091,.076,'eaffac')
    for s in S:
        x=s*.055
        m.ball(x,.136,.014,.074,.079,.069,g)
        m.ball(x,.139,.042,.054,.056,.028,cream)
        bead(x,.139,.058,.016,ink)
        m.ball(.081*s,.026,-.01,.081,.047,.095,g)
        for j in range(3):
            m.ball((.069+.018*j)*s,.014,.054,.026,.023,.046,'85de69')
        m.oval(s*.063,.1,.073,.013,.006,'ff98a2',8)
    m.strand([(-.034,.101,.086),(-.013,.09,.091),(.013,.09,.091),(.034,.101,.086)],.0025,'154838')
    for j in range(3):
        m.ball((j-1)*.02,.157-.008*abs(j-1),-.026,.023,.027,.028,'8acc41')
    m.heart(0,.051,.095,.011,'ff7098',.002)
    m.tag(.081,.069,.066,'plush')
    prize('prize_frog')

def dino():
    g='38bca8'
    m.ball(0,.084,0,.145,.15,.186,g,10,6)
    m.ball(0,.083,.058,.096,.126,.09,'ffe7a6')
    m.ball(0,.173,.038,.147,.122,.152,g,10,6,.78)
    m.ball(0,.152,.103,.125,.066,.072,'87e099')
    m.strand([(0,.066,-.064),(0,.046,-.125),(0,.036,-.169)],.024,g)
    for y,z in [(.223,.027),(.215,-.019),(.165,-.048),(.118,-.082),(.074,-.124)]:
        m.cone(0,y,z,.024,.045,orange,6)
    for s in S:
        m.ball(s*.05,.029,.028,.063,.056,.099,g)
        m.ball(s*.072,.106,.039,.038,.062,.044,g)
        for j in range(3):
            m.dot(s*(.036+j*.013),.023,.073,.007,cream)
            m.dot(s*.069,.1-j*.012,-.019-j*.015,.009,'96e770')
        m.oval(s*.022,.165,.14,.004,.003,'266562',6)
        bead(s*.036,.195,.108,.011,ink)
    m.strand([(-.028,.144,.137),(0,.14,.14),(.028,.144,.137)],.002,ink)
    m.tag(-.076,.097,.064,'plush')
    prize('prize_dino')

def octopus():
    m.ball(0,.125,0,.182,.163,.17,'8658cc',12,7,.8)
    for k in range(8):
        a=k*tau/8
        for r,y,w,c in [(.076,.047,.058,'9a66d9'),(.106,.028,.056,'bd8bfc'),(.13,.035,.038,'ffd3ed')]:
            m.ball(cos(a)*r,y,sin(a)*r,w,w,w,c,7,4)
    eyes(.036,.132,.083,.013)
    m.oval(0,.108,.087,.009,.011,'431e5a')
    m.oval(0,.104,.088,.006,.005,pink)
    m.wedge_star(-.051,.168,.066,.021,lemon,.005)
    m.cyl(0,.204,0,.049,.011,navy)
    m.cone(0,.205,0,.04,.025,cream,12,.048)
    m.wedge_star(0,.218,.044,.012,red,.005)
    m.tag(.067,.075,.065,'plush')
    prize('prize_octopus')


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
    for s in S:
        m.ring_xy(0,.055,s*.035,.044,.004,navy,20,4)
        m.ring_xy(0,.055,s*.038,.029,.002,cherry,18,4)
        for j in range(8):
            m.dot(.035*cos(j*pi/4),.055+.035*sin(j*pi/4),s*.038,.0025,cream)
    m.ring_xy(.02,.184,0,.011,.002,cream,10,4)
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
    for y,c in [(.058,navy),(.065,red),(.083,cyan),(.19,cherry)]:
        m.cyl(0,y,0,.043 if y<.18 else .034,.006,c,14)
    m.oval(0,.14,.047,.013,.013,navy,12)
    m.oval(-.004,.145,.048,.004,.004,ice,6)
    for s in S:
        m.poly([(s*.03,.11),(s*.076,.055),(s*.08,.006),(s*.034,.04)],.007,red,.014)
        m.tube((s*.045,.065,.009),(s*.073,.033,.009),.004,gold,5)
    m.wedge_star(0,.104,.044,.011,gold,.002)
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
    for s in S:
        m.tube((s*.04,.167,0),(s*.052,.167,0),.014,cherry,10)
        m.box(s*.067,.105,.017,.024,.03,.006,'d23853')
        m.oval(s*.016,.167,.045,.004,.006,white,6)
        m.ring_xy(s*.014,.07,.036,.006,.002,gold,8,4)
        for j in range(3): m.box(s*.025,.03+j*.006,.027,.027,.003,.003,chrome)
    m.box(0,.143,.035,.039,.008,.004,ink)
    for j in range(5): m.box((j-2)*.007,.143,.038,.004,.004,.003,cream)
    m.tube((.04,.097,-.02),(.077,.097,-.02),.004,brass,5)
    for s in S: m.ring_xy(.078,.097+s*.011,-.02,.011,.003,gold,8,4)
    m.tag(.055, .13, .04, 'toys')
    prize('prize_robot')


def top():
    m.lathe(0, 0, [(0, .002, black), (.015, .02, red), (.04, .05, red), (.055, .058, lemon), (.07, .05, cyan),
                   (.085, .02, cyan), (.09, .008, steel), (.13, .006, steel), (.135, .01, black)], 16)
    for k in range(6):
        a = k * tau / 6
        m.box(cos(a) * .052, .055, sin(a) * .052, .01, .014, .01, white)
    m.cyl(0,.053,0,.059,.013,navy,18)
    m.ring_xz(0,.045,0,.054,.003,cream,18,4)
    m.ring_xz(0,.077,0,.037,.006,pink,18,4)
    m.cyl(0,.116,0,.012,.021,red)
    for k in range(10):
        a=k*tau/10
        m.dot(.058*sin(a),.053,.058*cos(a),.004,lemon)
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
    for s in S:
        m.oval(0,.05,s*.052,.023,.023,navy,14,.003)
        m.wedge_star(0,.05,s*.056,.018,lemon,.003)
    m.oval(-.022,.078,.038,.011,.004,white,8)
    m.dot(-.032,.068,.035,.004,white)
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
    m.ring_xy(0,.21,.015,.077,.004,cream,24,5)
    bow(0,.126,.019,.034,cyan)
    for j in range(8): m.cyl(0,.015+j*.014,0,.0064,.005,pink,8)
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
    for j in range(3):
        for i in range(10):
            a=(i+j*.45)*tau/10
            r=[.038,.047,.045][j]
            m.ball(r*cos(a),.091+.023*j,r*sin(a),.032,.029,.032,[pink,cyan,lemon,violet,lime,red][(i+j*3)%6],6,4)
    m.cyl(0,.166,0,.04,.012,cherry,16)
    m.dot(0,.192,0,.009,gold)
    m.oval(0,.039,.057,.016,.016,chrome,12)
    m.box(0,.039,.061,.021,.006,.009,navy)
    m.box(0,.014,.054,.032,.009,.003,ink)
    m.box(0,.006,0,.112,.012,.111,'94203a')
    m.ball(-.025,.143,.046,.012,.027,.009,white)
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
    for s in S:
        m.tube((s*.048,.034,0),(s*.058,.034,0),.015,hot,8)
        for j in range(8):
            a=j*pi*.25
            m.tube((s*.057,.035,0),(s*.082,.035+.025*cos(a),.023*sin(a)),.004,cream if j%2 else pink,4)
    m.oval(0,.034,.033,.029,.02,cherry,12,.005)
    m.heart(0,.034,.039,.014,cream,.004)
    m.tag(0, .07, .025, 'sweets', .9)
    prize('prize_taffy')


def cotton_candy():
    m.cone(0, 0, 0, .006, .16, 'fff1d6', 10, .022)
    m.lathe(0, 0, [(.0, .006, 'e8d8b8'), (.16, .022, 'e8d8b8')], 10)
    for (x, y, z, r, c) in [(0, .2, 0, .07, 'ff9fd0'), (.04, .23, .02, .05, 'ffc4e3'), (-.04, .22, -.01, .055, 'b9e3ff'),
                            (0, .26, -.02, .05, 'ffb3d9'), (.02, .19, .05, .045, 'd2ecff'), (-.03, .18, .04, .04, 'ffd6ec')]:
        m.ball(x, y, z, r * 2, r * 1.8, r * 2, c, 9, 5, .9)
    for j in range(6): m.cyl(0,.02+j*.02,0,.0092+j*.002,.006,rose,10)
    bow(0,.149,.028,.027,hot)
    eyes(.026,.21,.071,.008)
    m.oval(0,.197,.074,.007,.006,ink,8)
    for x,y,z in [(-.04,.253,.042),(.062,.235,.064),(.021,.254,.049)]:
        m.wedge_star(x,y,z,.012,lemon,.003)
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
    for k in range(26):
        a=k*2.4
        x,z=.026*cos(a),.026*sin(a)
        y=.093+k*.006
        c=[cyan,sky,'9d66fd',pink,blush][int(k*5/26)]
        m.cone(x,y,z,.013,.024,c,5,.01)
        m.cone(x,y+.024,z,.01,.012,cream if k%4==0 else c,5)
    bow(0,.077,.012,.021,violet)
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
    for s in S:
        m.ball(s*.026,.103,.19,.02,.026,.022,white)
        m.dot(s*.032,.105,.198,.006,ink)
        m.ball(s*.033,.039,0,.021,.032,.12,orange)
        m.tube((s*.014,.031,-.083),(s*.017,.026,-.14),.006,orange,6)
        for i in [-1,0,1]:
            m.tube((s*.017,.026,-.14),(s*.017+i*.012,.018,-.158),.004,orange,5)
    m.oval(0,.088,.215,.014,.01,'752232',8)
    m.ring_xy(0,.088,.219,.014,.004,orange,10,4)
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
    for s in S:
        m.ring_xy(s*.04,.053,.011,.029,.004,'332245',14,4)
        m.tube((s*.035,.07,.017),(s*.048,.057,.017),.0027,white,5)
        m.ball(s*.024,.019,.036,.057,.025,.022,'391e2d')
        m.tube((s*.043,.018,.04),(s*.065,.03,.038),.006,'391e2d',5)
        m.oval(s*.01,.021,.057,.003,.002,'76392d',6)
    m.tag(.07, .02, .01, 'gags')
    prize('prize_groucho')


def whoopee():
    c = 'ff4a7a'
    m.ball(0, .025, 0, .16, .05, .16, c, 14, 6, .9)
    m.ball(0, .022, .095, .05, .03, .06, c, 8, 4)
    m.ball(0, .045, .01, .08, .006, .08, 'ff8fb0', 10, 3, .9)
    m.ring_xz(0,.022,0,.078,.003,'b0225e',20,4)
    for i in range(2): m.tube((-.024+i*.048,.052,.011),(-.024+i*.048,.059,.011),.008,ink,8)
    m.strand([(-.023,.054,-.011),(0,.055,-.024),(.023,.054,-.011)],.003,ink)
    m.oval(0,.023,.128,.019,.007,'751544',9)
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
    for j in range(5):
        m.dot((j-2)*.009,.016,.075,.004,'aaff67')
    m.heart(0,.011,-.115,.01,hot,.004)
    m.ring_xz(0,.008,-.137,.014,.003,green,10,4)
    for j in range(7): m.dot(.003*sin(j),.01,-.09+j*.018,.003,'bbff42')
    m.tag(.02, .02, -.1, 'gags')
    prize('prize_sticky_hand')


def kazoo():
    m.lathe(0, 0, [(0, .012, red), (.03, .016, red), (.1, .022, red), (.12, .02, red)], 12)
    m.tube((0, .085, 0), (0, .085, .028), .012, lemon, 10)
    m.disc(0, .085, .03, .01, .002, white)
    m.cyl(0,.112,0,.024,.013,hot,12)
    m.cyl(0,.121,0,.015,.003,ink,12)
    for j in range(3): m.cyl(0,.026+j*.018,0,.017+j*.002,.006,[gold,white,navy][j])
    m.ring_xy(0,.085,.031,.011,.003,sky,10,5)
    m.oval(0,.085,.033,.007,.007,ink,8)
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
    for s in S:
        m.tube((s*.021,.06,0),(s*.027,.086,0),.003,gold,5)
        for j in range(3): bead(s*(.013+j*.006),.064-.007*j,.008,.004,sky)
    m.ring_xz(0,.084,0,.022,.002,cream,10,4)
    m.wedge_star(.009,.096,.015,.007,white,.002,4,.23)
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
    for s in S:
        m.strand([(s*.04,.021,.017),(s*.02,.072,.017),(0,.1,.017)],.003,gold)
        m.ring_xy(s*.036,.039,.021,.012,.003,gold,10,4)
        bead(s*.036,.039,.026,.008,cyan)
    for j in range(9):
        m.dot(.015*(j-4),.02,.034-.003*abs(4-j),.006,cream)
    m.heart(0,.066,.029,.017,hot,.005)
    m.wedge_star(0,.101,.023,.014,sun,.004,4,.36)
    m.tag(.06, .02, .02, 'bling')
    prize('prize_tiara')


def wand():
    m.tube((0, 0, 0), (0, .2, 0), .006, 'ff9fd0', 6)
    m.strand([(0, .05, 0), (.008, .1, .004), (-.008, .15, -.004), (0, .2, 0)], .0025, white)
    m.wedge_star(0, .245, 0, .055, gold, .018)
    m.wedge_star(0, .245, .01, .03, lemon, .004)
    for s in S:
        m.strand([(0, .2, 0), (s * .03, .17, .005), (s * .04, .12, .0)], .003, pink)
    for j in range(4): m.cyl(0,.009+j*.046,0,.009,.008,gold,8)
    m.dot(0,.009,0,.014,violet)
    bow(0,.195,.01,.036,hot)
    m.ring_xy(0,.246,-.004,.042,.004,pink,18,4)
    m.heart(0,.245,.017,.018,hot,.006)
    m.oval(-.006,.251,.023,.004,.004,white,6)
    m.tag(.025, .1, .008, 'bling')
    prize('prize_wand')


def heart_shades():
    for s in S:
        m.heart(s * .036, .06, .006, .03, 'ff3b8f', .008)
        m.heart(s * .036, .06, .011, .022, '3a1440', .002)
        m.box(s * .075, .07, -.05, .006, .008, .1, 'ff3b8f')
    m.box(0, .068, .006, .02, .006, .006, 'ff3b8f')
    for s in S:
        m.box(s*.067,.07,.002,.021,.009,.01,cherry)
        m.tube((s*.037-.011,.069,.016),(s*.037,.053,.016),.003,rose,4)
        m.tube((s*.037-.003,.071,.016),(s*.037+.004,.061,.016),.0015,cream,4)
        m.wedge_star(s*.06,.079,.014,.01,sun,.003)
        m.tube((s*.075,.07,-.097),(s*.075,.048,-.116),.005,cherry,6)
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
    for i in range(18):
        a=i*tau/18
        x,y=.045*cos(a),.085+.045*sin(a)
        m.dot(x,y,.004,.007,[gold,'fff4ca',cyan,rose][i%4])
    m.ring_xy(0,.14,0,.011,.003,brass,10,4)
    m.tag(.06, .12, .01, 'bling')
    prize('prize_charm_bracelet')


# ── RETRO ───────────────────────────────────────────────────────────────
def handheld():
    # Battery compartment, ridged latch and cartridge on the reverse.
    m.box(0,.052,-.015,.08,.063,.003,'6a638c')
    m.box(0,.052,-.017,.074,.058,.002,'9992c6')
    for i in range(4): m.box(0,.074-.004*i,-.018,.022,.002,.002,'7971a7')
    m.box(0,.14,-.016,.075,.046,.004,ink)
    m.box(0,.144,-.018,.063,.038,.004,navy)
    m.box(0,.149,-.021,.055,.013,.002,gold)
    for x in S:
        for y in [.012,.105]: m.dot(x*.04,y,-.014,.0038,steel)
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
    m.box(0,.125,.021,.058,.046,.001,'9fd164')
    for i,row in enumerate(['0100010','1111111','1011101','1111111','0111110','0011100']):
        for j,v in enumerate(row):
            if v=='1': m.box((j-3)*.006,.143-i*.006,.022,.006,.006,.001,'253843')
    for i in range(5):
        m.box(.021+i*.005,.021,.016,.002,.017,.003,grape)
    for s in S:
        m.box(s*.048,.091,0,.005,.11,.018,'645784')
    m.box(0,.081,.018,.046,.004,.003,hot)
    m.box(0,.09,-.015,.068,.062,.004,'8878ae')
    m.tag(.055, .15, .01, 'retro')
    prize('prize_handheld')


def cartridge():
    # Recessed serial label and molded rails on the reverse.
    m.box(0,.064,-.009,.072,.074,.003,ink)
    m.box(0,.064,-.011,.066,.068,.003,'494261')
    m.box(0,.059,-.013,.051,.023,.002,'b9b3d6')
    for i in range(10):
        m.box(-.021+i*.0046,.059,-.014,.001*(1+i%3),.016,.001,navy)
    for i in range(3): m.box(0,.081+i*.005,-.013,.048,.002,.002,'9681ae')
    for x in S: m.dot(x*.038,.016,-.009,.003,steel)
    shell = '5b5a6e'
    m.box(0, .06, 0, .09, .11, .018, shell)
    m.box(0, .118, 0, .07, .012, .016, shell)
    m.box(0, .065, .0095, .07, .06, .002, 'ffd23c')
    m.box(0, .075, .011, .055, .02, .002, ink)
    m.wedge_star(0, .055, .011, .012, red, .002)
    for i in range(5):
        m.box(-.03 + i * .015, .006, .0, .008, .012, .016, gold)
    m.box(0,.067,.012,.063,.051,.003,navy)
    m.oval(0,.068,.016,.018,.018,orange,12)
    for j in range(4): m.box(0,.061-.005*j,.017,.043,.002,.001,cherry)
    for j in range(3): m.box(0,.101+j*.005,.011,.057,.0025,.002,'a79cce')
    m.wedge_star(-.02,.081,.017,.007,white,.002,4)
    for s in S: m.box(s*.04,.06,.009,.005,.092,.004,ink)
    m.tag(.05, .1, .01, 'retro')
    prize('prize_cartridge')


def joystick():
    m.box(0, .02, 0, .1, .04, .07, black)
    m.box(0, .041, 0, .09, .004, .06, cherry)
    m.tube((0, .04, 0), (0, .11, 0), .006, steel, 8)
    m.dot(0, .12, 0, .02, red)
    m.disc(.032, .045, .015, .01, .008, lemon, 10)
    m.disc(.032, .045, -.012, .01, .008, cyan, 10)
    m.cyl(0,.051,0,.019,.016,ink)
    m.cyl(0,.059,0,.014,.005,gold)
    m.oval(-.007,.128,.018,.006,.004,white,8)
    for j in range(4):
        m.box(-.029+j*.019,.022,.036,.011,.007,.002,[hot,orange,lemon,cyan][j])
    m.ring_xy(-.035,.067,-.02,.02,.003,chrome,14,4)
    m.tube((-.035,.04,-.02),(-.035,.05,-.02),.004,brass)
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
    for i,row in enumerate(rows):
        for j,ch in enumerate(row):
            if ch=='1':
                m.box((j-3)*px,.095-i*px,-.001,.022,.022,.017,'751743')
                if i>2: m.box((j-3)*px,.095-i*px,.0104,px,px,.001,'de1954' if i==3 else 'ac193f')
    m.box(0,.009,0,.046,.008,.028,brass)
    m.wedge_star(.029,.091,.013,.011,white,.002,4,.25)
    m.tag(.05, .03, .01, 'retro')
    prize('prize_pixel_heart')


def token_roll():
    m.tube((0, .02, -.06), (0, .02, .06), .02, 'e8c24a', 14)
    m.tube((0, .02, -.064), (0, .02, -.06), .017, 'ffe08a', 14)
    m.tube((0, .02, .06), (0, .02, .064), .017, 'ffe08a', 14)
    m.tube((0, .02, -.03), (0, .02, .03), .0205, cherry, 14)
    m.tube((.04, .004, .03), (.04, .008, .03), .018, 'ffd23c', 14)
    m.tube((.05, .004, -.01), (.05, .008, -.01), .018, 'ffd23c', 14)
    for i in range(11):
        z=-.059+.0118*i
        if abs(z)>.029: m.ring_xy(0,.02,z,.02,.0016,brass,14,4)
    m.oval(0,.02,.066,.014,.014,orange,14)
    m.wedge_star(0,.02,.067,.01,cream,.001)
    for z in [-.024,.024]: m.ring_xy(0,.02,z,.021,.002,cream,12,4)
    for x,z in [(.04,.03),(.05,-.01)]:
        m.tube((x,0,z),(x,.004,z),.018,brass,12)
        m.ring_xz(x,.008,z,.013,.0015,orange,10,4)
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
    for y,r in [(.047,.079),(.084,.029),(.147,.024),(.192,.058),(.323,.09),(.342,.093)]:
        m.ring_xz(0,y,0,r,.006,'fff197',22,5)
    for s in S:
        m.ring_xy(s*.089,.266,0,.036,.006,gold,16,5)
        m.dot(s*.037,.064,.086,.004,cream)
    m.oval(0,.258,.09,.043,.043,'cb6925',20,.013)
    m.ring_xy(0,.258,.09,.04,.004,lemon)
    m.wedge_star(0,.258,.097,.034,cream,.008)
    m.wedge_star(0,.4,.016,.024,hot,.006)
    m.box(0,.014,0,.171,.022,.17,navy)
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
    for s in S:
        for j in range(3):
            m.ball(s*(.121+j*.023),.207+j*.028,-.044-j*.025,.05,.137-.023*j,.077,[violet,blush,cream][j],10,5)
        m.ball(s*.048,.413,.133,.024,.047,.015,rose)
        m.oval(s*.05,.31,.257,.004,.006,white,6)
        for j in range(3): m.tube((s*(.062+.006*j),.311,.24),(s*(.07+.007*j),.327,.243),.002,ink)
        m.wedge_star(s*.131,.151,.016,.032,sun,.012)
    m.ring_xz(0,.223,.115,.088,.009,hot,16,5)
    bow(0,.2,.202,.054,pink)
    m.heart(0,.36,.237,.021,hot,.008)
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
    for y,r,c in [(.006,.086,brass),(.029,.086,cream),(.098,.087,'ffe27f')]:
        m.ring_xz(0,y,0,r,.006,c,24,5)
    for j in range(12):
        a=j*tau/12
        x,z=cos(a),sin(a)
        m.dot(x*.089,.05,z*.089,.006,cream)
        if j%2==0:
            m.strand([(x*.084,.116,z*.084),(x*.06,.151,z*.06),(0,.172,0)],.005,lemon)
    m.oval(0,.068,.094,.024,.028,brass,10,.006)
    bead(0,.068,.102,.019,'35bbfa')
    m.wedge_star(0,.187,0,.026,lemon,.007)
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
