"""Grandma White's parlour (the button room). Vertex-painted pieces in the Tide/Hallows kit style.
Run with Blender's Python module:  python3 art_pipeline/parlour.py   (pip install bpy; Blender 4.2+/5.x)
Godot coordinates: +Y up, +Z faces the room / the viewer. Pieces sit on y=0 unless noted.
"""
import sys
from math import pi, tau, sin, cos, sqrt, atan2
from pathlib import Path
from random import Random
sys.path.insert(0, str(Path(__file__).parent))
import bpy
import hallows as kit
from hallows import Shop, ROOT, tint

OUT = ROOT / 'assets/models/parlour'
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(1865)
rnd, pick = rng.uniform, rng.choice
S = (-1, 1)

ink = '2a1a22'
cocoa = '4a2a24'
walnut = '6a3f2c'
oak = '9a6440'
honey = 'c99559'
cream = 'fff3dc'
lace = 'fffaf2'
paper = 'f4e6c8'
rose = 'e86a86'
blush = 'f7b3bd'
berry = 'b02d4f'
wine = '7a1e3a'
lav = 'b9a3d9'
lilac = '8f74b8'
plum = '5a3a6e'
mint = '9fd9c0'
sage = '6f9a78'
leaf = '3f6b4a'
sky = '9cc8ea'
navy = '2c3a66'
gold = 'e8b84a'
brass = 'b8873a'
silver = 'c8ccd6'
skin = 'ffd9c4'
cheek = 'f08f8f'
hair = 'f4f1ee'
white = 'ffffff'
pink = 'ff9fb6'
flamingo = 'ff7f9e'
fl_dark = 'e2557a'
red = 'd8283a'
black = '1d1b22'
teal = '2aa3a3'
tea = '8a4a22'


class Parlour(Shop):
    def ship(self, name):
        if bpy.app.version < (4, 2, 0):
            # The older glTF exporter uses export_colors instead of export_vertex_color.
            kit.OUT = OUT
            return super().ship(name)
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        me.update()
        assert not me.validate(), name
        col = me.color_attributes.new(name='Enamel', type='BYTE_COLOR', domain='CORNER')
        me.color_attributes.active_color = col
        lut = {}
        for face, c in zip(me.polygons, self.colors):
            if c not in lut:
                lut[c] = tuple((v / 255) ** 2.2 for v in bytes.fromhex(c)) + (1.,)
            for i in face.loop_indices:
                col.data[i].color = lut[c]
        obj = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=str(OUT / (name + '.glb')), use_selection=True,
                                  export_vertex_color='ACTIVE', export_animations=False)
        bpy.data.objects.remove(obj)
        print('ASSET', name, len(me.polygons))

    # ── extra helpers ─────────────────────────────────────────────────
    def ball(self, x, y, z, w, h, d, c, p=.9, n=14, m=9):
        self.soft(x, y, z, w, h, d, c, p, n, m)

    def ring_sweep(self, rows, c, n=18, color_fn=None):
        """rows: (x,y,z,rx,rz). Lathe through elliptical rings; color_fn(i,j)->hex optional."""
        for j, (a, b) in enumerate(zip(rows, rows[1:])):
            for i in range(n):
                u, v = i * tau / n, (i + 1) * tau / n
                def p(r, t):
                    x, y, z, rx, rz = r
                    return (x + rx * cos(t), y, z + rz * sin(t))
                col = color_fn(i, j) if color_fn else c
                self.face([p(a, u), p(b, u), p(b, v), p(a, v)], col)

    def cap(self, x, y, z, rx, rz, c, n=18):
        self.face([(x + rx * cos(i * tau / n), y, z + rz * sin(i * tau / n)) for i in range(n)], c)

    def plank(self, x, y, z, w, h, d, c):
        self.box(x, y, z, w, h, d, c)

    def turned_leg(self, x, z, h, r, c=walnut, c2=honey):
        self.lathe(x, z, [(h * t, r * s, cc) for t, s, cc in
                          [(0, .7, ink), (.06, .9, c2), (.14, .65, c), (.45, .85, c), (.5, 1.15, c2),
                           (.56, .8, c), (.8, 1.1, c), (.9, .8, c2), (1, 1.05, c)]], 10)


m = Parlour()


def send(name):
    global m
    m.ship(name)
    m = Parlour()


def tartan(i, j, base=(red, '9e1426'), lines=(black, gold)):
    """A little red tartan: dark bands every 3rd row/col, thin gold over-check."""
    a = (i % 6 in (0, 1)) + (j % 6 in (0, 1))
    if i % 6 == 3 or j % 6 == 3:
        return lines[1] if (i + j) % 2 == 0 else base[0]
    return [base[0], base[1], lines[0]][a]


# ════════════════════════════════════════════════════════════════════════
# GRANDMA WHITE: rocking chair, seated body, head, sewing arm
# ════════════════════════════════════════════════════════════════════════

def rocking_chair():
    # Runners curve under the legs; origin is the runners' contact point so it can rock in Godot.
    for s in S:
        pts = []
        for k in range(17):
            t = (k / 16 - .5) * 1.1
            pts.append((s * .27, .03 + .52 * (1 - cos(t)) * 1.0, t * .62))
        m.strand(pts, .022, walnut)
        for z in (-.2, .22):
            m.tube((s * .25, .04, z), (s * .25, .44, z), .025, walnut, 8)
        for z, top in ((-.24, 1.18),):
            m.tube((s * .25, .42, z), (s * .23, top, z - .1), .026, walnut, 8)
            m.dot(s * .23, top + .02, z - .1, .035, honey)
        # arms
        m.tube((s * .27, .64, .22), (s * .27, .66, -.2), .03, walnut, 8)
        m.tube((s * .27, .44, .2), (s * .27, .64, .22), .022, walnut, 8)
        m.dot(s * .27, .65, .25, .04, honey)
    m.box(0, .44, .0, .56, .04, .48, oak)
    m.soft(0, .48, .01, .52, .07, .44, rose, .35)  # cushion
    for k in range(5):
        z = -.27 - .025 * k
        y = .56 + k * .14
        m.tube((-.23, y, z), (.23, y, z), .016, honey if k % 2 else walnut, 8)
    m.soft(0, .98, -.32, .5, .32, .06, blush, .4)  # back cushion
    m.box(0, 1.17, -.35, .5, .06, .05, walnut)
    send('rocking_chair')


def grandma_body():
    # Seated, facing +Z. Hips at y~.55 on the chair cushion.
    dress = lav
    dress2 = 'a891cc'
    # skirt over the lap, falling to the shins
    m.ball(0, .56, .06, .5, .2, .5, dress, .7)
    for s in S:
        m.ball(s * .1, .55, .2, .2, .16, .34, dress, .8)  # thighs
    m.ring_sweep([(0, .56, .26, .27, .12), (0, .36, .36, .3, .14), (0, .12, .38, .32, .16)], dress, 18,
                 lambda i, j: dress if i % 3 else dress2)
    # apron with lace hem
    m.ring_sweep([(0, .6, .3, .16, .02), (0, .2, .5, .2, .02)], cream, 8)
    for k in range(7):
        m.dot(-.18 + k * .06, .2, .51, .025, lace)
    # shins and slippers
    for s in S:
        m.tube((s * .1, .2, .38), (s * .1, .05, .4), .045, 'efe0d6', 8)
        m.ball(s * .1, .04, .46, .12, .07, .2, rose, .8)
        m.ball(s * .1, .07, .48, .07, .04, .06, lace, .9)
    # torso & shawl
    m.ball(0, .84, -.04, .36, .52, .28, dress, .75)
    m.ring_sweep([(0, 1.06, -.04, .17, .14), (0, .9, -.02, .25, .19), (0, .74, -.02, .27, .2)], pink, 16,
                 lambda i, j: pink if (i + j) % 2 else 'f58aa6')
    for k in range(9):  # shawl fringe
        t = -.8 + k * .2
        m.tube((sin(t) * .27, .74, cos(t) * .2 - .02), (sin(t) * .28, .66, cos(t) * .21 - .02), .008, 'f58aa6', 4)
    # lace collar & cameo
    for k in range(8):
        t = -1.2 + k * .34
        m.oval(sin(t) * .1, 1.07 - .015 * abs(k - 3.5), .09 + cos(t) * .02, .04, .03, lace, 10, .006)
    m.oval(0, 1.03, .125, .028, .036, gold, 12, .01)
    m.oval(0, 1.03, .136, .019, .026, cream, 12, .006)
    # left arm resting, holding an embroidery hoop on the lap
    m.tube((-.18, 1.0, -.03), (-.24, .78, .08), .055, dress, 8)
    m.tube((-.24, .78, .08), (-.1, .7, .25), .048, dress, 8)
    m.ball(-.08, .7, .27, .07, .05, .08, skin)
    hx, hy, hz = -.02, .72, .3
    # hoop (tilted ring) with linen and a stitched flamingo
    for k in range(16):
        a, b = k * tau / 16, (k + 1) * tau / 16
        m.tube((hx + .12 * cos(a), hy + .04 * sin(a), hz + .1 * sin(a)),
               (hx + .12 * cos(b), hy + .04 * sin(b), hz + .1 * sin(b)), .01, honey, 5)
    m.face([(hx + .11 * cos(k * tau / 16), hy + .036 * sin(k * tau / 16), hz + .09 * sin(k * tau / 16)) for k in range(16)], paper)
    m.oval(hx, hy + .012, hz, .028, .02, flamingo, 8)
    send('grandma_body')


def grandma_head():
    # Pivot at the neck (origin). Kind round face, white bun, spectacles, rosy cheeks.
    m.tube((0, -.06, 0), (0, .05, .01), .045, skin, 8)
    m.ball(0, .15, .03, .21, .23, .2, skin, .85)
    for s in S:
        m.oval(s * .065, .12, .128, .028, .02, cheek, 10, .004)
        # closed, smiling eyes (little arcs)
        m.strand([(s * .065 - .025, .17, .127), (s * .065, .182, .13), (s * .065 + .025, .17, .127)], .006, cocoa)
        # spectacles
        for k in range(12):
            a, b = k * tau / 12, (k + 1) * tau / 12
            m.tube((s * .065 + .035 * cos(a), .17 + .03 * sin(a), .135), (s * .065 + .035 * cos(b), .17 + .03 * sin(b), .135), .0045, gold, 4)
        m.tube((s * .1, .17, .135), (s * .105, .17, .04), .004, gold, 4)
    m.tube((-.03, .17, .14), (.03, .17, .14), .004, gold, 4)
    m.ball(0, .135, .135, .03, .03, .03, 'f2b09c')  # nose
    m.strand([(-.035, .085, .118), (0, .075, .125), (.035, .085, .118)], .006, berry)  # smile
    # hair: soft waves and a bun on top
    m.ball(0, .21, .0, .23, .17, .22, hair, .7)
    for s in S:
        m.ball(s * .09, .17, -.01, .08, .13, .15, hair, .8)
    m.ball(0, .31, -.04, .13, .1, .13, hair, .8)
    m.ball(0, .36, -.05, .08, .07, .08, 'ece6e0', .9)
    m.tube((-.06, .33, -.03), (.07, .37, -.07), .005, gold, 4)  # hair pin
    m.dot(.07, .37, -.07, .01, red)
    send('grandma_head')


def grandma_arm():
    # Right arm with needle; pivot at the shoulder. Sews in Godot by rotating this piece.
    m.tube((0, 0, 0), (.06, -.2, .1), .055, lav, 8)
    m.tube((.06, -.2, .1), (.0, -.26, .28), .048, lav, 8)
    m.ring_sweep([(.0, -.26, .27, .05, .05), (-.01, -.265, .3, .055, .055)], lace, 10)
    m.ball(-.01, -.26, .33, .065, .055, .07, skin)
    m.tube((-.02, -.24, .36), (-.03, -.16, .41), .0035, silver, 4)  # needle
    m.strand([(-.03, -.165, .41), (-.0, -.2, .42), (.02, -.28, .38)], .0028, flamingo)  # thread
    send('grandma_arm')


# ════════════════════════════════════════════════════════════════════════
# THE WHITE RABBIT (sits on the sewing table) in a plaid waistcoat
# ════════════════════════════════════════════════════════════════════════

def rabbit_body():
    fur, fur2 = 'fbfbf8', 'ecebea'
    m.ball(0, .11, -.01, .2, .2, .18, fur, .85)        # haunches
    for s in S:
        m.ball(s * .07, .04, .07, .07, .05, .14, fur2, .9)  # big feet
        m.ball(s * .07, .04, .14, .035, .025, .02, 'ffd6dd', .9)
    m.ball(0, .2, .0, .16, .22, .15, fur, .85)          # chest
    m.ball(0, .03, -.11, .07, .07, .07, white, .95)     # tail
    # waistcoat: tartan sweep around the chest, open at the front
    rows = [(0, .305, .0, .058, .055), (0, .25, .0, .084, .08), (0, .19, .0, .088, .083), (0, .135, .0, .078, .074)]
    for j, (a, b) in enumerate(zip(rows, rows[1:])):
        n = 22
        for i in range(n):
            if i in (4, 5, 6):  # front opening
                continue
            u, v = i * tau / n + pi * .06, (i + 1) * tau / n + pi * .06
            def p(r, t):
                x, y, z, rx, rz = r
                return (x + rx * cos(t) * 1.02, y, z + rz * sin(t) * 1.02)
            for kk in range(2):
                t0 = u + (v - u) * kk / 2
                t1 = u + (v - u) * (kk + 1) / 2
                y0, y1 = a[1], b[1]
                for ll in range(3):
                    ya = y0 + (y1 - y0) * ll / 3
                    yb = y0 + (y1 - y0) * (ll + 1) / 3
                    ra = (a[0], ya, a[2], a[3] + (b[3] - a[3]) * ll / 3, a[4] + (b[4] - a[4]) * ll / 3)
                    rb = (a[0], yb, a[2], a[3] + (b[3] - a[3]) * (ll + 1) / 3, a[4] + (b[4] - a[4]) * (ll + 1) / 3)
                    m.face([p(ra, t0), p(rb, t0), p(rb, t1), p(ra, t1)], tartan(i * 2 + kk, j * 3 + ll))
    for k in range(3):
        m.dot(.022, .27 - k * .045, .088, .008, gold)  # waistcoat buttons
    # lapels & cravat
    for s in S:
        m.poly([(s * .012, .31), (s * .05, .3), (s * .03, .24)], .084, '9e1426', .004)
    for s in S:
        m.poly([(0, .31), (s * .035, .33), (s * .035, .29)], .09, navy, .01)
    m.dot(0, .31, .094, .01, navy)
    # arms and paws holding the pocket watch
    for s in S:
        m.tube((s * .07, .27, .02), (s * .04, .19, .1), .025, fur, 6)
        m.ball(s * .03, .18, .115, .04, .035, .04, fur2, .9)
    # pocket watch (gold, with a chain to the waistcoat)
    m.disc(0, .2, .135, .035, .012, gold, 16)
    m.face([(.03 * cos(k * tau / 14), .2 + .03 * sin(k * tau / 14), .142) for k in range(14)], cream)
    m.tube((0, .2, .143), (0, .222, .144), .002, ink, 3)
    m.tube((0, .2, .143), (.014, .2, .144), .002, ink, 3)
    m.dot(0, .238, .135, .008, gold)
    m.strand([(0, .238, .135), (.03, .22, .1), (.04, .24, .087)], .002, gold)
    send('rabbit_body')


def rabbit_head():
    # Pivot at the neck. Ears are separate (rabbit_ear) so they can twitch.
    fur = 'fbfbf8'
    m.ball(0, .07, .02, .13, .12, .13, fur, .85)
    m.ball(0, .045, .075, .07, .05, .06, 'f6f3f0', .9)   # muzzle
    m.ball(0, .06, .105, .018, .014, .012, 'ff8fa8', .95)  # nose
    for s in S:
        m.ball(s * .04, .085, .07, .028, .032, .02, 'e5344f', .95)  # pink-red eyes
        m.dot(s * .04 + .007, .094, .081, .006, white)
        m.oval(s * .06, .05, .07, .016, .01, 'ffd0dc', 8, .002)
        for k in range(3):  # whiskers
            m.tube((s * .02, .045 + k * .006, .1), (s * .11, .05 + k * .012, .09), .0012, '9a9a9a', 3)
    send('rabbit_head')
    # one ear (mirrored in Godot)
    m.ball(0, .09, 0, .045, .2, .03, fur, .8)
    m.ball(0, .09, .008, .025, .16, .01, 'ffc4d2', .85)
    send('rabbit_ear')


# ════════════════════════════════════════════════════════════════════════
# GRANDMA'S SEWING TABLE (the shop counter) + notions on the wall
# ════════════════════════════════════════════════════════════════════════

def sewing_table():
    # Round table, skirted cloth. Top at y=.74, radius .42.
    m.turned_leg(0, 0, .7, .05)
    m.disc(0, .03, 0, .22, .05, walnut, 16)
    m.disc(0, .72, 0, .42, .04, oak, 24)
    m.cap(0, .746, 0, .44, .44, lace, 24)
    m.ring_sweep([(0, .745, 0, .44, .44), (0, .5, 0, .47, .47)], lace, 24, lambda i, j: lace if i % 2 else 'fff1e6')
    m.cap(0, .748, 0, .3, .3, 'f6dbe6', 24)  # embroidered centre doily
    for k in range(24):
        a = k * tau / 24
        m.dot(.47 * cos(a), .5, .47 * sin(a), .018, lace)
    # sewing basket (back left), tomato pincushion, spools, scissors, thimble
    bx, bz = -.18, -.1
    m.ring_sweep([(bx, .745, bz, .13, .1), (bx, .86, bz, .16, .12)], honey, 16, lambda i, j: honey if i % 2 else oak)
    m.cap(bx, .75, bz, .13, .1, oak, 16)
    for k, c in enumerate([rose, lav, mint, sky]):
        m.ball(bx - .06 + k * .04, .86, bz + (.02 if k % 2 else -.03), .07, .06, .07, c, .9)
    m.strand([(bx - .16, .86, bz), (bx, .98, bz), (bx + .16, .86, bz)], .008, oak)
    m.ball(.2, .79, .08, .1, .085, .1, red, .9)  # pincushion
    m.tube((.2, .83, .08), (.2, .86, .08), .006, leaf, 4)
    for k in range(6):
        a = k * tau / 6
        m.tube((.2 + .04 * cos(a), .8, .08 + .04 * sin(a)), (.2 + .06 * cos(a), .84, .08 + .06 * sin(a)), .0025, silver, 3)
        m.dot(.2 + .06 * cos(a), .84, .08 + .06 * sin(a), .007, pick([gold, pink, sky, white]))
    for k, c in enumerate([pink, sky, gold, mint, berry]):
        x, z = .02 + k * .06, -.25 + (k % 2) * .05
        m.disc(x, .76, z, .02, .03, honey, 8)
        m.disc(x, .78, z, .017, .03, c, 8)
        m.disc(x, .8, z, .02, .01, honey, 8)
    for s in S:  # scissors
        m.oval(-.05 + s * .02, .75, .2, .018, .012, flamingo, 8, .004)
    m.tube((-.05, .751, .19), (.05, .751, .12), .004, silver, 4)
    m.tube((-.05, .751, .19), (.04, .751, .16), .004, silver, 4)
    m.disc(.05, .76, .22, .013, .025, silver, 10)  # thimble
    send('sewing_table')


def notions_wall():
    # Spool rack + a little sign board above Grandma. Faces +Z; hangs on the wall (back at z=0).
    m.box(0, 1.6, .02, 1.0, .9, .04, walnut)
    m.frame(0, 1.6, .045, 1.0, .9, .02, .04, honey)
    for r in range(4):
        y = 1.28 + r * .2
        m.box(0, y, .06, .9, .02, .06, oak)
        for k in range(9):
            x = -.4 + k * .1
            c = ['e86a86', '9cc8ea', 'e8b84a', '9fd9c0', 'b9a3d9', 'ff7f50', 'fff3dc', '6f9a78', '2c3a66'][(k + r * 2) % 9]
            m.tube((x, y + .01, .06), (x, y + .1, .06), .004, honey, 4)
            m.disc(x, y + .055, .06, .028, .07, c, 10)
            m.disc(x, y + .015, .06, .033, .01, honey, 10)
            m.disc(x, y + .095, .06, .033, .01, honey, 10)
    # sign board
    m.box(0, 2.26, .03, .96, .26, .03, cream)
    m.frame(0, 2.26, .05, .96, .26, .015, .02, gold)
    for s in S:
        m.strand([(s * .3, 2.39, .03), (s * .2, 2.55, .02)], .004, gold)
    send('notions_wall')


def dress_form():
    m.lathe(0, 0, [(0, .02, walnut), (.03, .18, walnut), (.05, .02, walnut)], 3)
    for k in range(3):
        a = k * tau / 3
        m.tube((0, .05, 0), (.26 * cos(a), .02, .26 * sin(a)), .015, walnut, 6)
    m.tube((0, .05, 0), (0, .9, 0), .018, honey, 8)
    m.ring_sweep([(0, .9, 0, .14, .1), (0, 1.05, 0, .16, .11), (0, 1.2, 0, .13, .09), (0, 1.4, 0, .17, .11), (0, 1.5, 0, .1, .07), (0, 1.56, 0, .04, .04)], cream, 16)
    # half-made dress: plaid bodice and a pinned skirt panel
    m.ring_sweep([(0, 1.18, 0, .14, .1), (0, 1.38, 0, .18, .12)], wine, 16, lambda i, j: tartan(i * 2, j * 4, (wine, '5a1230'), (ink, rose)))
    m.ring_sweep([(0, 1.18, 0, .15, .11), (0, .82, 0, .3, .22)], black, 16, lambda i, j: black if i % 2 else '2f2a35')
    for k in range(9):
        a = k * tau / 9
        m.dot(.3 * cos(a), .84, .22 * sin(a), .012, lace)
    m.tube((0, 1.56, 0), (0, 1.66, 0), .012, honey, 6)
    m.dot(0, 1.68, 0, .03, honey)
    for k in range(5):
        m.dot(-.08 + k * .04, 1.3, .12, .006, pick([red, gold, sky]))  # pins
    m.strand([(-.1, 1.42, .1), (0, 1.47, .11), (.12, 1.43, .1), (.17, 1.2, .1)], .006, 'e9d27a')  # tape measure
    send('dress_form')


# ════════════════════════════════════════════════════════════════════════
# THE BUTTON HUTCH (25 cubbies) and jar caps
# ════════════════════════════════════════════════════════════════════════
HUTCH_W, HUTCH_D, COL_W, ROW_H, ROW0 = 2.62, .48, .5, .44, .18


def hutch():
    w, d = HUTCH_W, HUTCH_D
    top = ROW0 + 5 * ROW_H
    m.box(0, ROW0 * .5, 0, w + .06, ROW0, d + .04, cocoa)          # plinth
    m.box(0, top / 2 + .05, -d / 2 + .01, w, top, .02, sage)      # back panel
    for c in range(5):                                            # wallpaper stripes on the back
        for r in range(5):
            x, y = (c - 2) * COL_W, ROW0 + r * ROW_H + ROW_H / 2
            m.box(x, y, -d / 2 + .025, COL_W - .06, ROW_H - .05, .005, 'a9cbb0' if (c + r) % 2 else '93bd9f')
            m.star(x, y + .1, -d / 2 + .03, .03, cream)
    for s in S:                                                   # sides with carved pilasters
        m.box(s * w / 2, top / 2 + .04, 0, .05, top + .08, d, walnut)
        m.box(s * (w / 2 + .03), top / 2 + .04, d / 2 - .02, .05, top, .04, oak)
        for k in range(6):
            m.dot(s * (w / 2 + .03), .4 + k * .38, d / 2 + .005, .018, honey)
    for r in range(6):                                            # shelves
        y = ROW0 + r * ROW_H
        m.box(0, y, 0, w, .03, d, oak)
        m.box(0, y + .005, d / 2 - .005, w, .045, .02, honey)
    for c in range(1, 5):                                         # dividers
        x = (c - 2.5) * COL_W
        m.box(x, top / 2 + .09, 0, .025, top - ROW0, d - .02, oak)
    # cornice & a scalloped crest with a big carved button in the middle
    m.box(0, top + .05, .01, w + .12, .1, d + .08, walnut)
    m.box(0, top + .11, .03, w + .18, .04, d + .1, honey)
    for k in range(13):
        x = -w / 2 + .1 + k * (w - .2) / 12
        m.oval(x, top + .17, d / 2 + .02, .1, .06, walnut, 12, .03)
    m.oval(0, top + .32, d / 2 + .03, .26, .2, walnut, 20, .04)
    m.oval(0, top + .32, d / 2 + .05, .2, .15, cream, 20, .01)   # plaque (Godot writes on it)
    for s in S:
        m.oval(s * .55, top + .25, d / 2 + .03, .1, .1, honey, 16, .03)
        m.oval(s * .55, top + .25, d / 2 + .05, .075, .075, rose, 16, .01)
        for hx, hy in ((-.02, -.02), (.02, -.02), (.02, .02), (-.02, .02)):
            m.oval(s * .55 + hx, top + .25 + hy, d / 2 + .062, .008, .008, ink, 6, .002)
    send('hutch')


def jar_caps():
    for k, (a, b) in enumerate([(red, cream), (navy, cream), (rose, cream), (sage, cream)]):
        n = 20
        def gingham(i, j):
            return a if (i % 2 == 0 and j % 2 == 0) else (tint(a, 1.45) if (i + j) % 2 else b)
        # flat top + a gathered skirt with a scalloped hem
        for j in range(3):
            r0, r1 = .045 * j, .045 * (j + 1)
            for i in range(n):
                u, v = i * tau / n, (i + 1) * tau / n
                m.face([(r0 * cos(u), .03, r0 * sin(u)), (r1 * cos(u), .03, r1 * sin(u)), (r1 * cos(v), .03, r1 * sin(v)), (r0 * cos(v), .03, r0 * sin(v))], gingham(i, j))
        rows = [(0, .03, 0, .135, .135), (0, .0, 0, .14, .14), (0, -.035, 0, .145, .145)]
        m.ring_sweep(rows, a, n, lambda i, j: gingham(i, j + 3))
        for i in range(n):
            t = (i + .5) * tau / n
            m.dot(.146 * cos(t), -.04, .146 * sin(t), .014, tint(a, 1.3))
        m.ring_sweep([(0, -.006, 0, .121, .121), (0, -.022, 0, .121, .121)], gold, 20)  # ribbon band
        for s in S:  # bow at the front
            m.ball(s * .03, -.012, .126, .05, .03, .012, gold, .8)
            m.tube((s * .01, -.016, .126), (s * .035, -.06, .13), .006, gold, 4)
        m.dot(0, -.012, .128, .012, tint(gold, .85))
        send('jar_cap_%d' % k)


# ════════════════════════════════════════════════════════════════════════
# THE MAD TEA PARTY
# ════════════════════════════════════════════════════════════════════════
TABLE_W, TABLE_D, TABLE_Y = 3.3, 1.05, .74


def tea_table():
    w, d, y = TABLE_W, TABLE_D, TABLE_Y
    for sx in S:
        for sz in S:
            m.turned_leg(sx * (w / 2 - .18), sz * (d / 2 - .12), y - .02, .045)
    m.box(0, y - .02, 0, w, .04, d, oak)
    m.box(0, y + .002, 0, w + .02, .006, d + .02, lace)              # cloth top
    for sx in S:                                                    # drop at the ends
        m.box(sx * (w / 2 + .012), y - .14, 0, .006, .28, d + .02, lace)
    for sz in S:
        m.box(0, y - .14, sz * (d / 2 + .012), w + .02, .28, .006, lace)
    for k in range(40):                                             # lace scallops along the hems
        x = -w / 2 + k * w / 39
        for sz in S:
            m.oval(x, y - .28, sz * (d / 2 + .016), .045, .03, 'fff0e4', 10, .004)
    for k in range(11):
        z = -d / 2 + k * d / 10
        for sx in S:
            m.oval(sx * (w / 2 + .016), y - .28, z, .045, .03, 'fff0e4', 10, .004)
    m.box(0, y + .006, 0, w - .4, .004, .36, rose)                  # runner
    for k in range(18):
        m.star(-w / 2 + .3 + k * (w - .6) / 17, y + .009, 0, .03, blush)
    send('tea_table')


def teapot(x, y, z, r, body, trim, yaw=0.):
    ca, sa = cos(yaw), sin(yaw)
    def rot(px, pz):
        return x + px * ca - pz * sa, z + px * sa + pz * ca
    m.lathe(x, z, [(y + r * t, r * s, c) for t, s, c in [(0, .55, trim), (.08, .82, body), (.35, 1., body), (.62, .9, body), (.78, .62, trim), (.8, .5, body), (.95, .3, body), (1.02, .12, trim)]], 14)
    sx, sz = rot(r * .85, 0)
    tx, tz = rot(r * 1.5, 0)
    m.tube((sx, y + r * .35, sz), (tx, y + r * .8, tz), r * .1, body, 6)
    hx0, hz0 = rot(-r * .85, 0)
    hx1, hz1 = rot(-r * 1.25, 0)
    m.strand([(hx0, y + r * .7, hz0), (hx1, y + r * .62, hz1), (hx1, y + r * .3, hz1), (hx0, y + r * .2, hz0)], r * .07, trim)
    for k in range(6):  # roses painted on the side
        a = k * tau / 6
        m.dot(x + cos(a) * r * .98, y + r * .45, z + sin(a) * r * .98, r * .1, rose if k % 2 else leaf)


def cup(x, y, z, c, saucer=True):
    if saucer:
        m.lathe(x, z, [(y, .065, c), (y + .012, .075, cream), (y + .016, .02, c)], 14)
    m.lathe(x, z, [(y + .015, .025, c), (y + .02, .035, cream), (y + .06, .048, cream), (y + .065, .045, c)], 12)
    m.cap(x, y + .055, z, .04, .04, tea, 10)
    m.strand([(x + .045, y + .055, z), (x + .07, y + .045, z), (x + .045, y + .03, z)], .006, c)


def tea_things():
    y = TABLE_Y + .008
    teapot(-1.05, y, .05, .12, cream, gold, .4)
    teapot(.95, y, -.12, .1, sky, gold, 2.4)
    seats = [(-1.2, .36), (-.45, .36), (.3, .36), (1.1, .36), (-1.2, -.36), (-.45, -.36), (.3, -.36), (1.1, -.36), (-1.5, 0), (1.5, 0)]
    for k, (cx, cz) in enumerate(seats):
        cup(cx, y, cz, [rose, sky, mint, lav, gold, pink][k % 6])
        if k % 3 == 0:  # some knocked over / stacked, it is a mad tea party
            cup(cx + .05, y + .07, cz + .01, [lav, mint][k % 2], False)
    # three-tier cake stand with little cakes
    cx, cz = -.35, -.05
    m.tube((cx, y, cz), (cx, y + .42, cz), .008, gold, 6)
    for k, (h, r) in enumerate([(.02, .16), (.18, .12), (.32, .085)]):
        m.disc(cx, y + h, cz, r, .012, cream, 18)
        for j in range(5 - k):
            a = j * tau / (5 - k) + k
            px, pz = cx + cos(a) * r * .6, cz + sin(a) * r * .6
            m.disc(px, y + h + .025, pz, .022, .03, [pink, cream, 'c97c4b'][j % 3], 8)
            m.dot(px, y + h + .045, pz, .01, red if j % 2 else white)
    m.dot(cx, y + .44, cz, .015, gold)
    # jam tarts, heart-shaped (the Queen's!) on a plate
    px, pz = .55, .1
    m.disc(px, y + .006, pz, .13, .012, cream, 18)
    for j in range(5):
        a = j * tau / 5
        hx, hz = px + cos(a) * .07, pz + sin(a) * .07
        m.disc(hx, y + .018, hz, .035, .016, 'd89b5b', 10)
        m.cap(hx, y + .027, hz, .022, .022, red, 10)
    # sugar bowl and milk jug
    m.lathe(-.72, -.18, [(y, .04, gold), (y + .02, .06, cream), (y + .07, .055, cream), (y + .08, .03, gold), (y + .1, .008, gold)], 12)
    m.lathe(-.58, -.24, [(y, .03, cream), (y + .07, .04, cream), (y + .1, .03, cream), (y + .11, .036, sky)], 12)
    # bread & butter with a pocket watch in it (the best butter)
    m.disc(1.05, y + .006, .14, .1, .012, cream, 16)
    m.box(1.05, y + .03, .14, .1, .04, .06, 'ffe9a8')
    m.disc(1.07, y + .055, .15, .03, .01, gold, 14)
    m.cap(1.07, y + .061, .15, .025, .025, cream, 12)
    # golden key
    m.tube((-.1, y + .005, .32), (.02, y + .005, .32), .005, gold, 5)
    for k in range(8):
        a, b = k * tau / 8, (k + 1) * tau / 8
        m.tube((-.12 + .018 * cos(a), y + .005, .32 + .018 * sin(a)), (-.12 + .018 * cos(b), y + .005, .32 + .018 * sin(b)), .004, gold, 4)
    m.box(.01, y + .005, .335, .012, .006, .02, gold)
    send('tea_things')
    # dormouse asleep in a teapot (separate, it breathes)
    teapot(0, 0, 0, .13, mint, gold, 1.0)
    m.ball(0, .155, 0, .1, .07, .09, 'b69472', .85)          # dormouse head poking out of the lid
    for s in S:
        m.ball(s * .045, .19, -.01, .04, .045, .015, 'c9a483', .9)
        m.strand([(s * .022 - .012, .16, .044), (s * .022, .155, .046), (s * .022 + .012, .16, .044)], .003, ink)  # closed eyes
    m.dot(0, .145, .05, .01, pink)
    send('dormouse_pot')


def chairs():
    # four mismatched chairs, seat height ~.46, facing +Z
    def seat(c, cushion):
        m.box(0, .44, 0, .46, .04, .44, c)
        m.soft(0, .48, .01, .42, .06, .4, cushion, .4)
    # a: ladder-back walnut
    for sx in S:
        for sz in S:
            m.turned_leg(sx * .2, sz * .19, .43, .022)
        m.tube((sx * .2, .44, -.19), (sx * .2, 1.06, -.22), .022, walnut, 8)
        m.dot(sx * .2, 1.08, -.22, .03, honey)
    for k in range(4):
        m.box(0, .62 + k * .13, -.21, .4, .05, .025, walnut)
    seat(walnut, rose)
    send('chair_a')
    # b: balloon-back, painted white with pink upholstery
    for sx in S:
        for sz in S:
            m.turned_leg(sx * .2, sz * .19, .43, .022, 'f3ece4', gold)
    pts = [(sin(t) * .21, .72 + .22 * (1 - cos(t)) * .9, -.22) for t in [i * pi / 12 - pi / 2 for i in range(13)]]
    m.strand([(-.2, .46, -.2)] + [(p[0], p[1], p[2]) for p in pts[:7]], .02, 'f3ece4')
    m.strand([(p[0], p[1], p[2]) for p in pts[6:]] + [(.2, .46, -.2)], .02, 'f3ece4')
    m.soft(0, .84, -.22, .34, .32, .05, pink, .45)
    seat('f3ece4', pink)
    send('chair_b')
    # c: lilac velvet wing armchair (the head of the table)
    velvet = '9a6fbf'
    m.soft(0, .28, 0, .78, .36, .72, velvet, .3)
    m.soft(0, .52, .05, .6, .14, .6, 'b48fd0', .35)
    for s in S:
        m.soft(s * .34, .62, .02, .14, .32, .66, velvet, .35)
        m.soft(s * .36, .78, .34, .12, .14, .1, 'b48fd0', .6)
        m.soft(s * .3, 1.02, -.22, .16, .52, .3, velvet, .4)   # wings
        m.turned_leg(s * .3, .28, .14, .03)
        m.turned_leg(s * .3, -.28, .14, .03)
    m.soft(0, .98, -.3, .62, .82, .16, velvet, .35)
    for k in range(5):
        m.dot(-.2 + k * .1, 1.05, -.21, .012, gold)
    send('chair_c')
    # d: mint-painted windsor
    for sx in S:
        for sz in S:
            m.tube((sx * .18, 0, sz * .17), (sx * .2, .44, sz * .19), .02, mint, 8)
    for k in range(7):
        x = -.18 + k * .06
        m.tube((x, .46, -.2), (x * 1.1, 1.0, -.25), .01, mint, 5)
    m.strand([(-.24, .98, -.24), (0, 1.04, -.26), (.24, .98, -.24)], .025, mint)
    seat(sage, cream)
    send('chair_d')


def top_hat():
    m.disc(0, .01, 0, .2, .02, black, 20)
    m.lathe(0, 0, [(0.01, .12, black), (.12, .118, black), (.2, .13, black), (.24, .135, black), (.25, .12, black)], 18)
    m.ring_sweep([(0, .045, 0, .124, .124), (0, .08, 0, .122, .122)], 'b3443c', 18)
    m.box(.09, .07, .085, .07, .05, .004, paper)    # the 10/6 price card (text in Godot)
    m.oval(-.08, .065, .1, .03, .02, gold, 8, .006)
    send('top_hat')


def cake_and_bottle():
    # EAT ME: a slice of currant cake on a plate, a little card on a toothpick
    m.disc(0, .006, 0, .11, .012, cream, 18)
    for k, (h0, h1, c) in enumerate([(.012, .045, 'e8c48a'), (.045, .055, pink), (.055, .09, 'e8c48a'), (.09, .105, cream)]):
        m.poly([(0, 0), (.09, -.05), (.09, .05)], 0, c)
        # wedge prism
        pts = [(0, -.0), (.085, -.045), (.085, .045)]
        for a, b in zip(pts, pts[1:] + pts[:1]):
            m.face([(a[0] - .03, h0, a[1]), (b[0] - .03, h0, b[1]), (b[0] - .03, h1, b[1]), (a[0] - .03, h1, a[1])], c if a != pts[1] else tint(c, .85))
        m.face([(p[0] - .03, h1, p[1]) for p in pts], c)
    for k in range(5):
        m.dot(-.03 + .02 + k * .012, .07, (k % 3 - 1) * .015, .005, cocoa)  # currants
    m.dot(.03, .118, 0, .012, red)
    m.tube((.03, .13, 0), (.045, .15, .005), .002, leaf, 3)
    m.tube((-.0, .1, .0), (-.0, .17, .0), .0025, honey, 3)
    m.box(0, .17, .0, .07, .04, .004, paper)          # card: "EAT ME" written in Godot
    send('cake_slice')
    # DRINK ME bottle with a paper label on a string
    m.lathe(0, 0, [(0, .035, '6fd3c9'), (.02, .045, '6fd3c9'), (.11, .045, '6fd3c9'), (.15, .02, '6fd3c9'), (.18, .012, '6fd3c9'), (.19, .016, honey), (.21, .014, honey)], 14)
    m.cap(0, .1, 0, .04, .04, '3fb3a8', 14)
    m.strand([(0, .17, .012), (.02, .14, .04), (.03, .1, .05)], .0015, honey)
    m.box(.03, .085, .052, .06, .04, .003, paper)     # tag: "DRINK ME" written in Godot
    send('drink_me')


# ════════════════════════════════════════════════════════════════════════
# SITTING ROOM
# ════════════════════════════════════════════════════════════════════════

def sofa():
    chintz = ['f7d6dc', 'f2c4cc']
    def chz(i, j):
        return rose if (i * 3 + j * 5) % 11 == 0 else chintz[(i + j) % 2]
    m.soft(0, .25, 0, 2.0, .32, .82, 'e9b7c0', .3)
    for k in range(3):
        m.soft(-.62 + k * .62, .5, .06, .6, .16, .62, chintz[k % 2], .4)
        m.dot(-.62 + k * .62, .58, .2, .012, rose)
    m.soft(0, .86, -.32, 1.9, .62, .2, 'f7d6dc', .35)
    m.soft(0, 1.13, -.32, .9, .18, .2, 'f7d6dc', .55)                # camelback hump
    for s in S:
        m.soft(s * .96, .62, .02, .2, .36, .84, 'e9b7c0', .3)
        m.ring_sweep([(s * .96, .78, .42, .1, .1), (s * .96, .78, -.4, .1, .1)], 'f2c4cc', 10)
        for sz in S:
            m.turned_leg(s * .9, sz * .32, .1, .03)
    for k in range(14):  # rose sprigs on the back
        x = -.85 + k * .13
        m.dot(x, .8 + .12 * sin(k * 1.7), -.21, .025, rose if k % 3 else leaf)
    for s in S:  # throw cushions
        m.soft(s * .66, .72, -.14, .34, .3, .12, lav if s < 0 else mint, .5)
        for k in range(6):
            m.dot(s * .66 - .14 + k * .056, .58, -.08, .01, lace)
    send('sofa')
    # wing armchair (by the fire)
    m.soft(0, .26, 0, .86, .34, .8, '7fa88a', .3)
    m.soft(0, .5, .06, .62, .14, .62, '9cc4a6', .4)
    for s in S:
        m.soft(s * .38, .6, .02, .14, .34, .74, '7fa88a', .35)
        m.soft(s * .33, 1.05, -.26, .18, .56, .34, '7fa88a', .4)
        for sz in S:
            m.turned_leg(s * .34, sz * .3, .1, .03)
    m.soft(0, 1.0, -.34, .7, .86, .16, '7fa88a', .35)
    m.soft(0, .78, -.24, .5, .3, .1, cream, .5)  # antimacassar
    send('armchair')


def card_plush():
    # A soft playing card (seven of hearts) with stubby arms & legs, button eyes and a stitched smile.
    w, h, d = .24, .34, .06
    m.soft(0, h / 2 + .08, 0, w, h, d, lace, .25)
    m.frame(0, h / 2 + .08, d / 2 + .002, w - .03, h - .03, .003, .006, red)
    def heart(x, y, r, c, z=d / 2 + .004):
        pts = []
        for i in range(16):
            t = tau * i / 16
            px = 16 * sin(t) ** 3
            py = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
            pts.append((x + px / 17 * r, y + py / 17 * r))
        m.poly(pts, z, c)
    for x, y in [(-.06, .36), (.06, .36), (0, .31), (-.06, .2), (.06, .2), (-.06, .14), (.06, .14)]:
        heart(x, y, .018, red)
    for s in S:
        m.disc(s * .05, .26, d / 2 + .01, .022, .012, black, 12)        # button eyes…
        for hx, hy in ((-.006, -.006), (.006, .006), (.006, -.006), (-.006, .006)):
            m.oval(s * .05 + hx, .26 + hy, d / 2 + .017, .003, .003, lace, 4, .001)
        m.tube((s * w / 2, .27, 0), (s * (w / 2 + .1), .2, .03), .018, red, 6)    # arms
        m.ball(s * (w / 2 + .11), .19, .035, .04, .04, .035, lace, .9)          # mitten hands
        m.tube((s * .06, .09, .0), (s * .07, -.0, .08), .02, red, 6)          # legs
        m.ball(s * .07, .0, .1, .05, .035, .07, black, .9)                    # boots
    m.strand([(-.03, .228, d / 2 + .006), (0, .218, d / 2 + .008), (.03, .228, d / 2 + .006)], .003, black)
    m.box(0, .45, d / 2 + .004, .03, .04, .003, red)  # little '7' plate (the rank)
    send('card_plush')


def fireplace():
    w, h = 1.9, 1.25
    m.box(0, h - .03, 0, w + .2, .06, .4, walnut)              # mantel shelf
    m.box(0, h - .09, .02, w + .1, .06, .34, oak)
    for s in S:
        m.box(s * (w / 2 - .14), (h - .12) / 2, 0, .26, h - .12, .32, cream)
        for k in range(5):
            m.oval(s * (w / 2 - .14), .2 + k * .2, .165, .05, .05, rose if k % 2 else sage, 10, .01)  # tiles
    m.box(0, h - .24, 0, w - .5, .3, .32, cream)
    m.oval(0, h - .24, .165, .18, .09, gold, 16, .01)
    m.box(0, .45, -.08, w - .55, .9, .14, '2a1f22')            # firebox
    m.box(0, .02, .1, w + .3, .04, .55, '8b8079')              # hearth slab
    for k in range(3):                                         # logs
        m.tube((-.3 + k * .05, .12 + k * .04, -.02 + k * .03), (.3 - k * .05, .1 + k * .05, .02 - k * .03), .05, cocoa, 8)
    for k in range(5):                                         # grate
        m.tube((-.32 + k * .16, .05, .06), (-.32 + k * .16, .24, .07), .008, ink, 4)
    m.tube((-.34, .1, .07), (.34, .1, .07), .01, ink, 4)
    send('fireplace')


def mantel_things():
    # On the mantel shelf (local y=0 is the shelf top): flamingo figurines, carriage clock, candles.
    def flamingo_fig(x, z, yaw):
        c, sn = cos(yaw), sin(yaw)
        def r(px, pz):
            return x + px * c - pz * sn, z + px * sn + pz * c
        bx, bz = r(0, 0)
        m.disc(bx, .01, bz, .05, .02, gold, 10)
        lx, lz = r(0, 0)
        m.tube((lx, .02, lz), (lx, .2, lz), .005, fl_dark, 4)
        kx, kz = r(-.03, 0)
        m.tube((lx, .11, lz), (kx, .15, kz), .005, fl_dark, 4)  # tucked leg
        m.ball(bx, .25, bz, .13, .09, .07, flamingo, .85)
        nx, nz = r(.05, 0)
        hx, hz = r(.035, .0)
        m.strand([(nx, .27, nz), (nx + .01, .36, nz), (hx, .42, hz)], .012, flamingo)
        m.ball(hx, .43, hz, .035, .03, .03, flamingo, .9)
        tx, tz = r(.065, 0)
        m.tube((hx, .43, hz), (tx, .4, tz), .008, ink, 4)
        wx, wz = r(-.02, 0)
        m.ball(wx, .26, wz, .08, .05, .075, fl_dark, .8)
    flamingo_fig(-.75, 0, .3)
    flamingo_fig(.75, 0, pi - .3)
    m.box(0, .1, 0, .16, .2, .1, gold)                          # carriage clock
    m.disc(0, .12, .055, .055, .01, cream, 16)
    m.tube((0, .12, .062), (0, .155, .062), .003, ink, 3)
    m.tube((0, .12, .062), (.025, .12, .062), .003, ink, 3)
    m.strand([(-.06, .2, 0), (0, .25, 0), (.06, .2, 0)], .008, gold)
    for x in (-.45, .45):
        m.lathe(x, 0, [(0, .04, gold), (.02, .015, gold), (.12, .012, gold), (.13, .03, gold)], 10)
        m.taper(x, .13, 0, .14, cream)
    send('mantel_things')


def cheshire_frame():
    # Wall-mounted. The picture rail projects 60 mm, so the backing extends
    # from the wall to 65 mm and the entire painting sits in front of it.
    m.box(0, 0, .033, .682, .882, .064, walnut)
    m.frame(0, 0, .068, .70, .90, .042, .061, brass)
    m.frame(0, 0, .088, .688, .888, .015, .038, gold)
    m.frame(0, 0, .095, .661, .861, .006, .009, 'ffe397')
    m.frame(0, 0, .084, .603, .803, .014, .018, '794039')
    m.frame(0, 0, .091, .586, .786, .008, .009, gold)
    for s in S:
        for t in S:
            m.oval(.321*s, .421*t, .101, .022, .022, '964443', 12, .009)
            m.star(.321*s, .421*t, .103, .018, 'ffe7a1')

    m.box(0, 0, .068, .595, .795, .008, '20122e')
    # The last faint stripes of a cat disappearing into the dark.
    for j in range(7):
        y = (j - 3) * .099
        m.poly([(-.271, y+.018), (0, y-.004), (.271, y+.018),
                (.271, y-.012), (0, y-.036), (-.271, y-.012)], .073, '36204b')
    for s in S:
        for x, y, r in [(.213, .269, .026), (.12, -.26, .016), (.222, -.185, .011)]:
            m.star(s*x, y, .074, r, '995c9e')
        x = s * .119
        m.oval(x, .129, .075, .082, .058, '120e21', 24)
        m.oval(x, .126, .076, .070, .047, 'fa923c', 24)
        m.oval(x, .121, .077, .063, .039, 'ffdc59', 24)
        m.oval(x, .124, .078, .018, .043, '190e23', 14)
        m.oval(x-.017, .143, .079, .010, .011, cream, 10)
        for j in range(2):
            y = .034 - .023*j
            m.poly([(s*.11, y), (s*.251, y+.035-.028*j), (s*.135, y-.007)], .075, 'b474bb')
    m.poly([(-.032, .051), (.032, .051), (0, .022)], .076, 'f394b6')

    # Both edges run from left to right. Tile the crescent in narrow quads
    # so the exporter never has to triangulate a concave or crossing outline.
    def edge(u, depth):
        return (.229*u, .009 - depth*(1-u*u))

    for j in range(32):
        a, b = -1 + j/16, -1 + (j+1)/16
        points = [edge(a, .072), edge(b, .072)]
        if b < 1:
            points.append(edge(b, .183))
        if a > -1:
            points.append(edge(a, .183))
        m.poly(points, .076, 'fa91bb')
    for j in range(12):
        a, b = (j-6)*.15+.008, (j-5)*.15-.008
        m.poly([edge(a, .086), edge(b, .086), edge(b*.96, .168),
                edge(a*.96, .168)], .077, 'fff3df')
    send('frame_cheshire')


def frames():
    def gilt(w, h):
        m.frame(0, 0, 0, w, h, .05, .07, gold)
        m.frame(0, 0, .02, w - .12, h - .12, .02, .02, brass)
    cheshire_frame()
    # A flamingo print
    w, h = .5, .64
    gilt(w, h)
    m.box(0, 0, -.005, w - .1, h - .1, .01, '9fd9c0')
    m.oval(0, -.02, .006, .09, .06, flamingo, 14)
    m.strand([(.06, 0, .008), (.08, .1, .008), (.04, .17, .008)], .012, flamingo)
    m.oval(.04, .18, .01, .025, .02, flamingo, 10)
    m.tube((.04, .18, .012), (.075, .16, .012), .006, ink, 4)
    m.tube((0, -.06, .008), (0, -.24, .008), .004, fl_dark, 4)
    send('frame_flamingo')
    # A cross-stitch sampler in a hoop: "WE'RE ALL MAD HERE" (text in Godot)
    for k in range(24):
        a, b = k * tau / 24, (k + 1) * tau / 24
        m.tube((.3 * cos(a), .3 * sin(a), 0), (.3 * cos(b), .3 * sin(b), 0), .018, honey, 6)
    m.face([(.29 * cos(k * tau / 24), .29 * sin(k * tau / 24), -.004) for k in range(24)], paper)
    for k in range(20):
        a = k * tau / 20
        m.star(.24 * cos(a), .24 * sin(a), .002, .018, [rose, sage, lav, sky][k % 4])
    m.strand([(0, .3, 0), (0, .36, 0)], .006, red)
    for s in S:
        m.ball(s * .03, .36, .0, .05, .03, .01, red, .8)
    send('sampler')


def grandfather_clock():
    m.box(0, .08, 0, .58, .16, .38, cocoa)
    m.box(0, .95, 0, .46, 1.6, .3, walnut)
    m.box(0, .95, .152, .3, 1.0, .01, '3a2620')      # pendulum window (dark)
    m.frame(0, .95, .16, .34, 1.04, .02, .025, honey)
    m.box(0, 1.95, 0, .56, .44, .36, walnut)
    m.disc(0, 1.95, .19, .17, .02, cream, 24)
    m.ring_sweep([(0, 1.95, .2, .175, .175), (0, 1.95, .21, .19, .19)], gold, 24)
    for k in range(12):
        a = k * tau / 12
        m.box(.14 * sin(a), 1.95 + .14 * cos(a), .205, .01, .018, .004, ink)
    m.tube((0, 1.95, .21), (.06, 2.03, .21), .006, ink, 3)   # five to (always late)
    m.tube((0, 1.95, .21), (-.03, 2.07, .21), .004, ink, 3)
    m.box(0, 2.2, 0, .62, .06, .4, honey)
    m.crest(0, 2.23, .2, .3, .2, walnut)
    for s in S:
        m.dot(s * .26, 2.28, .15, .03, gold)
    send('grandfather_clock')
    m.tube((0, 0, 0), (0, -.72, 0), .006, gold, 4)
    m.disc(0, -.78, 0, .08, .015, gold, 18)
    m.face([(.065 * cos(k * tau / 16), -.78 + .065 * sin(k * tau / 16), .009) for k in range(16)], 'ffe08a')
    send('clock_pendulum')


def bookshelf():
    w, h, d = 1.0, 1.9, .34
    for s in S:
        m.box(s * w / 2, h / 2, 0, .04, h, d, walnut)
    m.box(0, h / 2, -d / 2, w, h, .02, cocoa)
    for k in range(6):
        m.box(0, .06 + k * .36, 0, w, .03, d, oak)
    m.box(0, h + .03, .01, w + .08, .06, d + .04, honey)
    cols = [wine, navy, sage, plum, honey, rose, leaf, cocoa, lav, sky]
    for r in range(4):
        x = -w / 2 + .06
        y = .08 + r * .36
        while x < w / 2 - .1:
            bw = rnd(.03, .055)
            bh = rnd(.2, .3)
            if r == 2 and x > .1:
                break
            m.book(x + bw / 2, y, .0, bw, bh, .22, pick(cols))
            x += bw + .003
    for k in range(3):  # teacups on the third shelf
        cup(.2 + k * .1, .8, .0, [rose, sky, mint][k])
    send('bookshelf')


def lamps():
    # fringed floor lamp
    m.disc(0, .02, 0, .16, .04, brass, 16)
    m.tube((0, .02, 0), (0, 1.45, 0), .016, brass, 8)
    m.ring_sweep([(0, 1.62, 0, .14, .14), (0, 1.42, 0, .26, .26)], pink, 18, lambda i, j: pink if i % 2 else blush)
    for k in range(36):
        a = k * tau / 36
        m.tube((.26 * cos(a), 1.42, .26 * sin(a)), (.26 * cos(a), 1.36, .26 * sin(a)), .005, rose, 3)
    send('floor_lamp')
    # flamingo lamp: a flamingo on one leg balancing a shade on its head
    m.disc(0, .02, 0, .15, .04, gold, 16)
    m.tube((0, .02, 0), (0, .62, 0), .014, fl_dark, 6)
    m.tube((0, .4, 0), (-.08, .48, .02), .012, fl_dark, 6)
    m.tube((-.08, .48, .02), (-.02, .55, .03), .012, fl_dark, 6)
    m.ball(0, .72, 0, .3, .22, .18, flamingo, .85)
    m.ball(-.08, .72, 0, .2, .14, .19, fl_dark, .8)
    m.strand([(.12, .76, 0), (.16, .9, 0), (.1, 1.02, 0), (.06, 1.14, 0)], .03, flamingo)
    m.ball(.06, 1.17, 0, .07, .06, .06, flamingo, .9)
    m.tube((.08, 1.17, 0), (.15, 1.12, 0), .015, ink, 5)
    m.dot(.07, 1.19, .03, .008, ink)
    m.tube((.06, 1.2, 0), (.06, 1.28, 0), .008, gold, 4)
    m.ring_sweep([(.06, 1.42, 0, .12, .12), (.06, 1.26, 0, .22, .22)], 'fff0e0', 16)
    for k in range(16):
        a = k * tau / 16
        m.dot(.06 + .22 * cos(a), 1.26, .22 * sin(a), .012, flamingo)
    send('flamingo_lamp')


def window():
    w, h = 1.2, 1.5
    m.frame(0, 1.45, 0, w + .1, h + .1, .1, .06, cream)
    m.box(0, 1.45, -.01, .04, h, .06, cream)
    m.box(0, 1.45 + .1, -.01, w, .04, .06, cream)
    m.box(0, .68, .08, w + .3, .05, .2, cream)                    # sill
    m.lathe(.3, .12, [(.7, .06, 'c46a4a'), (.8, .07, 'c46a4a'), (.81, .055, cocoa)], 10)  # pot
    for k in range(7):
        a = k * tau / 7
        m.leaf(.3, .8, .12, .12 * cos(a), .12, .12 * sin(a), .04, leaf)
    m.dot(.3, .9, .12, .03, rose)
    for s in S:  # lace curtains, gathered with tie-backs
        for k in range(8):
            x0 = s * (w / 2 + .05 - k * .045)
            pts = [(x0, 2.25, .1 + .02 * (k % 2))]
            for j in range(1, 9):
                y = 2.25 - j * .22
                pull = .12 * (1 - abs(y - 1.4) / .85) if y > .55 else 0
                pts.append((x0 - s * pull * (k / 8), y, .12 + .025 * (k % 2)))
            for a, b in zip(pts, pts[1:]):
                m.face([a, (a[0] + s * .05, a[1], a[2] + .01), (b[0] + s * .05, b[1], b[2] + .01), b], lace if k % 2 else 'fff0f4')
        m.tube((s * (w / 2 - .05), 1.42, .15), (s * (w / 2 + .12), 1.4, .15), .015, rose, 6)
    m.box(0, 2.28, .12, w + .5, .14, .08, rose)                   # valance
    for k in range(14):
        m.oval(-(w + .4) / 2 + k * (w + .4) / 13, 2.2, .165, .05, .035, rose, 10, .005)
    send('window')


def wonderland_bits():
    # umbrella stand with flamingo croquet mallets and a curled-up hedgehog ball
    m.lathe(0, 0, [(0, .13, navy), (.04, .15, cream), (.55, .14, cream), (.58, .16, navy)], 16)
    for k in range(10):
        a = k * tau / 10
        m.dot(.15 * cos(a), .3, .15 * sin(a), .02, sky)
    for s in S:
        x = s * .05
        m.tube((x, .1, 0), (x + s * .04, 1.0, 0), .012, fl_dark, 5)       # legs (handle)
        m.ball(x + s * .05, 1.08, 0, .16, .1, .09, flamingo, .85)          # body upside down
        m.strand([(x + s * .05, 1.12, .03), (x + s * .1, 1.2, .05), (x + s * .08, 1.28, .04)], .016, flamingo)
        m.ball(x + s * .08, 1.3, .04, .04, .035, .035, flamingo, .9)
        m.tube((x + s * .08, 1.3, .06), (x + s * .1, 1.27, .09), .008, ink, 4)
    send('umbrella_stand')
    for k in range(40):
        a, b = rnd(0, tau), rnd(-1, 1)
        r = sqrt(1 - b * b)
        p = (.07 * r * cos(a), .07 + .07 * b, .07 * r * sin(a))
        m.tube(p, (p[0] * 1.5, .07 + (p[1] - .07) * 1.5, p[2] * 1.5), .006, '6a4a3a', 3)
    m.ball(0, .07, 0, .14, .14, .14, 'a07a5e', .9)
    m.ball(0, .06, .07, .04, .03, .03, 'e8c8a8', .9)
    m.dot(0, .065, .09, .006, ink)
    send('hedgehog')
    # the tiny door, low on the wall (back at z=0)
    m.box(0, .3, .02, .5, .62, .04, cream)
    m.crest(0, .6, .045, .25, .12, cream)
    m.box(0, .26, .04, .36, .5, .03, berry)
    pts = [(.18 * cos(t), .51 + .1 * sin(t)) for t in [i * pi / 12 for i in range(13)]] + [(-.18, .01), (.18, .01)]
    m.poly(pts, .06, berry)
    for k in range(3):
        m.box(0, .1 + k * .16, .062, .3, .01, .004, wine)
    m.dot(.12, .28, .07, .018, gold)
    m.oval(.12, .23, .065, .012, .022, ink, 8, .004)  # keyhole
    send('tiny_door')
    # painting the roses red: a stand with a vase of half-painted roses, a pot of paint and a brush
    m.lathe(0, 0, [(0, .18, walnut), (.04, .05, walnut), (.62, .04, walnut), (.66, .2, oak), (.7, .2, walnut)], 12)
    m.lathe(0, 0, [(.7, .08, cream), (.82, .12, cream), (.96, .07, cream), (1.0, .09, sky)], 14)
    for k in range(9):
        a = k * tau / 9
        x, z = .09 * cos(a), .09 * sin(a)
        top = (x * 1.6, 1.3 + .1 * sin(k * 2.1), z * 1.6)
        m.tube((x * .5, .95, z * .5), top, .006, leaf, 4)
        m.leaf(top[0] * .8, top[1] - .15, top[2] * .8, .05, .02, .04, .03, leaf)
        c = red if k % 3 == 0 else (white if k % 3 == 1 else 'f7a6b2')  # white, red, and one caught mid-paint
        m.ball(*top, .07, .06, .07, c, .7)
        m.ball(top[0], top[1] + .02, top[2], .04, .03, .04, tint(c, .9) if c != white else 'f2f2f2', .9)
    m.lathe(.28, .05, [(0, .07, silver), (.12, .07, silver), (.125, .06, red)], 12)
    m.tube((.28, .12, .05), (.38, .3, .1), .008, honey, 5)
    m.ball(.27, .11, .05, .03, .02, .03, red, .9)
    send('rose_stand')
    # a toadstool footstool with a blue caterpillar plush
    m.lathe(0, 0, [(0, .12, cream), (.25, .1, cream), (.28, .05, cream)], 12)
    m.ball(0, .32, 0, .5, .2, .5, red, .7)
    for k in range(9):
        a = k * 2.4
        r = .15 * sqrt(k / 9)
        m.dot(r * cos(a), .41 - r * .2, r * sin(a), .025, white)
    for k in range(6):
        m.ball(-.12 + k * .045, .45 + .03 * sin(k * 1.4) + (.06 if k == 5 else 0), .0, .06, .06, .06, '5b9bd5' if k % 2 else '4a86c0', .9)
    for s in S:
        m.dot(.11, .53, s * .02, .008, ink)
    send('mushroom_stool')


def cookie_tin():
    blue, blue2 = '3d6db5', '2f5799'
    m.ring_sweep([(0, .0, 0, .19, .19), (0, .17, 0, .19, .19)], blue, 22, lambda i, j: blue if i % 2 else blue2)
    m.cap(0, .005, 0, .19, .19, blue2, 22)
    for k in range(22):  # white Danish lace pattern band
        a = k * tau / 22
        m.oval(.195 * cos(a), .09, 0, .0, .0, white, 3)
        m.dot(.193 * cos(a), .09, .193 * sin(a), .012, white)
        m.dot(.193 * cos(a + .14), .12, .193 * sin(a + .14), .008, white)
    m.ring_sweep([(0, .165, 0, .195, .195), (0, .175, 0, .195, .195)], gold, 22)
    m.ring_sweep([(0, .17, 0, .18, .18), (0, .17, 0, .19, .19)], blue2, 22)
    m.cap(0, .14, 0, .18, .18, '2a2232', 22)  # dark inside (buttons sit on top)
    send('cookie_tin')
    m.disc(0, .015, 0, .205, .03, blue, 24)
    m.cap(0, .031, 0, .2, .2, blue2, 24)
    for k in range(10):
        a = k * tau / 10
        m.star(.12 * cos(a), .032, .12 * sin(a), .025, white)
    m.oval(0, .033, 0, .07, .05, cream, 16)
    send('tin_lid')


def chandelier():
    m.ring_sweep([(0, 0, 0, .3, .3), (0, .03, 0, .3, .3)], gold, 24)
    m.tube((0, 0, 0), (0, .7, 0), .015, gold, 6)
    m.lathe(0, 0, [(-.12, .02, gold), (-.05, .08, gold), (0, .05, gold)], 12)
    for k in range(6):
        a = k * tau / 6
        x, z = .3 * cos(a), .3 * sin(a)
        m.strand([(x * .1, .02, z * .1), (x * .6, .1, z * .6), (x, .02, z)], .01, gold)
        # an upside-down teacup as a little lampshade
        m.lathe(x, z, [(-.02, .02, gold), (-.03, .05, [rose, sky, mint][k % 3]), (-.1, .065, cream), (-.105, .06, [rose, sky, mint][k % 3])], 12)
        m.dot(x, -.11, z, .02, 'fff5c8')
        m.strand([(x + .06, -.03, z), (x + .085, -.05, z), (x + .06, -.075, z)], .005, cream)
    send('chandelier')


def coat_rack():
    m.disc(0, .02, 0, .22, .04, walnut, 16)
    m.tube((0, .02, 0), (0, 1.75, 0), .025, walnut, 8)
    for k in range(4):
        a = k * tau / 4 + .4
        m.strand([(0, 1.6, 0), (.12 * cos(a), 1.65, .12 * sin(a)), (.16 * cos(a), 1.72, .16 * sin(a))], .012, honey)
    m.dot(0, 1.78, 0, .04, honey)
    # Alice's plaid scarf hung on a peg, and Grandma's straw bonnet with a ribbon
    pts = [(.12, 1.66, .02), (.13, 1.35, .06), (.1, .95, .05)]
    for a, b in zip(pts, pts[1:]):
        for k in range(6):
            t0, t1 = k / 6, (k + 1) / 6
            m.face([(a[0] - .06, a[1] + (b[1] - a[1]) * t0, a[2]), (a[0] + .06, a[1] + (b[1] - a[1]) * t0, a[2]),
                    (a[0] + .06, a[1] + (b[1] - a[1]) * t1, a[2]), (a[0] - .06, a[1] + (b[1] - a[1]) * t1, a[2])], tartan(k, int(a[1] * 10)))
    m.lathe(-.12, -.05, [(1.62, .16, 'e8c870'), (1.64, .16, 'e8c870'), (1.66, .09, 'e8c870'), (1.76, .08, 'e8c870'), (1.78, .02, 'e8c870')], 14)
    m.ring_sweep([(-.12, 1.66, -.05, .095, .095), (-.12, 1.69, -.05, .09, .09)], lav, 14)
    send('coat_rack')


def side_table():
    m.turned_leg(0, 0, .6, .04)
    m.disc(0, .03, 0, .18, .04, walnut, 14)
    m.disc(0, .61, 0, .3, .03, oak, 20)
    m.cap(0, .627, 0, .24, .24, lace, 20)
    for k in range(16):
        a = k * tau / 16
        m.dot(.25 * cos(a), .625, .25 * sin(a), .015, lace)
    send('side_table')


if __name__ == '__main__':
    which = sys.argv[1:] or ['all']
    if 'cheshire_frame' in which:
        cheshire_frame()
    for fn in [rocking_chair, grandma_body, grandma_head, grandma_arm, rabbit_body, rabbit_head,
               sewing_table, notions_wall, dress_form, hutch, jar_caps, tea_table, tea_things, chairs,
               top_hat, cake_and_bottle, sofa, card_plush, fireplace, mantel_things, frames,
               grandfather_clock, bookshelf, lamps, window, wonderland_bits, cookie_tin, chandelier,
               coat_rack, side_table]:
        if 'all' in which or fn.__name__ in which:
            fn()
