"""Arcade Prize Vault furniture: vault door, Sort-O-Tron, toss pedestal, backboard, claw machine,
arcade cabinets, pinball, prize counter, TIX-E the ticket robot, display cases and odds and ends.
Imported by arcade.py (python3 art_pipeline/arcade.py props)."""
from math import pi, tau, sin, cos, sqrt
from random import Random
from arcade import Arcade, OUT, S, tint
from arcade import (ink, night, grape, white, cream, black, chrome, steel, gunmetal, gold, brass, red, cherry, pink,
                    blush, orange, lemon, lime, green, mint, cyan, sky, blue, navy, violet, purple)

rng = Random(1981)
rnd = rng.uniform
m = Arcade()


def send(name):
    global m
    m.ship(name)
    m = Arcade()


vault = '8a93a6'
vault_dk = '5d6478'
vault_lt = 'c3cad8'
cab_dk = '1e1838'


def bolt_ring(cx, cy, z, r, n, rad, c=vault_lt, depth=.05):
    for k in range(n):
        a = k * tau / n
        m.tube((cx + cos(a) * r, cy + sin(a) * r, z), (cx + cos(a) * r, cy + sin(a) * r, z + depth), rad, c, 8)


def disc_xy(cx, cy, z, r, c, n=32, depth=0.):
    m.poly([(cx + cos(k * tau / n) * r, cy + sin(k * tau / n) * r) for k in range(n)], z, c, depth)


def annulus_xy(cx, cy, z, r0, r1, c, n=32):
    for k in range(n):
        a0, a1 = k * tau / n, (k + 1) * tau / n
        m.face([(cx + cos(a0) * r1, cy + sin(a0) * r1, z), (cx + cos(a0) * r0, cy + sin(a0) * r0, z),
                (cx + cos(a1) * r0, cy + sin(a1) * r0, z), (cx + cos(a1) * r1, cy + sin(a1) * r1, z)], c)


def drum_xy(cx, cy, z0, z1, r, c, n=32):
    for k in range(n):
        a0, a1 = k * tau / n, (k + 1) * tau / n
        m.face([(cx + cos(a0) * r, cy + sin(a0) * r, z0), (cx + cos(a0) * r, cy + sin(a0) * r, z1),
                (cx + cos(a1) * r, cy + sin(a1) * r, z1), (cx + cos(a1) * r, cy + sin(a1) * r, z0)], c)


# ════════════════════════════════════════════════════════════════════════
# THE VAULT: south wall with a round opening, the open vault door, the tunnel
# ════════════════════════════════════════════════════════════════════════

HOLE_R = 1.45
HOLE_Y = 1.5


def vault_wall():
    """South wall (16 x 5.2) with the round vault opening. Faces +Z... authored facing +Z, Godot turns it."""
    W, H, n = 16., 5.2, 48
    pts = [(cos(k * tau / n) * HOLE_R, HOLE_Y + sin(k * tau / n) * HOLE_R) for k in range(n)]
    # Fan quads from the hole edge out to the wall rectangle edge (projected along the ray).
    def edge(x, y):
        dx, dy = x, y - HOLE_Y
        t = min((W / 2) / abs(dx) if dx else 1e9, (H - HOLE_Y) / dy if dy > 0 else (HOLE_Y / -dy if dy < 0 else 1e9))
        return (dx * t, HOLE_Y + dy * t)
    corners = [(W / 2, H), (-W / 2, H), (-W / 2, 0), (W / 2, 0)]
    for k in range(n):
        a, b = pts[k], pts[(k + 1) % n]
        ea, eb = edge(*a), edge(*b)
        quad = [a, ea, eb, b]
        # add a rectangle corner if the projected edge wraps one
        for cx, cy in corners:
            ang = lambda p: atan2_(p[1] - HOLE_Y, p[0])
            if _between(ang((cx, cy)), ang(ea), ang(eb)):
                quad = [a, ea, (cx, cy), eb, b]
        m.face([(x, y, 0) for x, y in quad], '6c6584')
    # tunnel lining: a short steel drum
    drum_xy(0, HOLE_Y, -1.2, 0, HOLE_R, vault_dk, n)
    # heavy frame rings around the hole
    annulus_xy(0, HOLE_Y, .12, HOLE_R, HOLE_R + .42, vault, n)
    drum_xy(0, HOLE_Y, 0, .12, HOLE_R + .42, vault_dk, n)
    drum_xy(0, HOLE_Y, 0, .12, HOLE_R, vault_lt, n)
    annulus_xy(0, HOLE_Y, .14, HOLE_R + .1, HOLE_R + .3, vault_lt, n)
    bolt_ring(0, HOLE_Y, .12, HOLE_R + .21, 24, .03, gold, .04)
    # hinge blocks on the left (the door swings into the room on that side)
    for y in (HOLE_Y + .9, HOLE_Y - .9):
        m.box(-HOLE_R - .55, y, .2, .4, .45, .35, vault_dk)
        m.tube((-HOLE_R - .55, y - .3, .38), (-HOLE_R - .55, y + .3, .38), .07, vault_lt, 12)
    # gold VAULT plaque
    m.box(0, HOLE_Y + HOLE_R + .62, .1, 1.5, .34, .06, brass)
    m.box(0, HOLE_Y + HOLE_R + .62, .13, 1.4, .26, .01, '3a2466')
    send('vault_wall')


def atan2_(y, x):
    from math import atan2
    return atan2(y, x) % tau


def _between(a, lo, hi):
    if lo <= hi:
        return lo < a < hi
    return a > lo or a < hi


def vault_door():
    """The open door disc. Origin at the hinge axis; the door's face points +Z when closed."""
    R, T = HOLE_R + .12, .5
    cx = R + .55  # hinge sits left of the opening
    # disc body
    disc_xy(cx, HOLE_Y, T / 2, R, vault, 48)
    disc_xy(cx, HOLE_Y, -T / 2, R, vault_dk, 48)
    drum_xy(cx, HOLE_Y, -T / 2, T / 2, R, vault_dk, 48)
    # stepped plug on the back (the bit that seals into the frame)
    drum_xy(cx, HOLE_Y, -T / 2 - .25, -T / 2, R - .14, vault_lt, 48)
    disc_xy(cx, HOLE_Y, -T / 2 - .25, R - .14, '6f778a', 48)
    # the inside face: the bolt-work behind a brass ring, gears and rods (what you see from inside the vault)
    zb = -T / 2 - .26
    disc_xy(cx, HOLE_Y, zb - .01, .32, brass, 28)
    annulus_xy(cx, HOLE_Y, zb - .02, .2, .32, gold, 28)
    for k in range(10):
        a = k * tau / 10
        m.tube((cx + cos(a) * .3, HOLE_Y + sin(a) * .3, zb - .03), (cx + cos(a) * (R - .3), HOLE_Y + sin(a) * (R - .3), zb - .03), .028, vault_lt, 8)
        m.box(cx + cos(a) * (R - .28), HOLE_Y + sin(a) * (R - .28), zb - .04, .1, .1, .05, brass)
    for (gx, gy, gr, teeth) in [(.55, .35, .22, 12), (-.45, .5, .17, 10), (.2, -.62, .2, 11), (-.6, -.35, .14, 9)]:
        pts = []
        for j in range(teeth * 2):
            a = j * pi / teeth
            r = gr if j % 2 == 0 else gr * .8
            pts.append((cx + gx + cos(a) * r, HOLE_Y + gy + sin(a) * r))
        m.poly(pts, zb - .05, brass, .03)
        disc_xy(cx + gx, HOLE_Y + gy, zb - .085, gr * .3, vault_lt, 12)
    annulus_xy(cx, HOLE_Y, zb - .1, R - .2, R - .12, gold, 48)
    # concentric rings and bolts on the face
    for r, c in [(R - .08, vault_lt), (R - .42, vault_lt), (.55, vault_lt)]:
        annulus_xy(cx, HOLE_Y, T / 2 + .01, r - .05, r, c, 48)
    bolt_ring(cx, HOLE_Y, T / 2, R - .25, 20, .035, gold, .05)
    # locking bolts sticking out of the rim
    for k in range(10):
        a = k * tau / 10
        x, y = cx + cos(a) * (R - .14), HOLE_Y + sin(a) * (R - .14)
        m.tube((x, y, -T / 2 - .12), (x + cos(a) * .3, y + sin(a) * .3, -T / 2 - .12), .06, vault_lt, 10)
    # the big wheel handle
    m.tube((cx, HOLE_Y, T / 2), (cx, HOLE_Y, T / 2 + .25), .09, vault_lt, 14)
    m.ring_xy(cx, HOLE_Y, T / 2 + .25, .48, .04, gold, 28, 6)
    for k in range(3):
        a = k * tau / 3 + pi / 2
        m.tube((cx, HOLE_Y, T / 2 + .25), (cx + cos(a) * .48, HOLE_Y + sin(a) * .48, T / 2 + .25), .03, gold, 8)
        m.dot(cx + cos(a) * .56, HOLE_Y + sin(a) * .56, T / 2 + .25, .06, cherry)
    m.dot(cx, HOLE_Y, T / 2 + .27, .11, gold)
    # combination dial
    m.tube((cx + .85, HOLE_Y + .55, T / 2), (cx + .85, HOLE_Y + .55, T / 2 + .08), .16, vault_lt, 24)
    for k in range(12):
        a = k * tau / 12
        m.box(cx + .85 + cos(a) * .13, HOLE_Y + .55 + sin(a) * .13, T / 2 + .085, .012, .03, .004, ink)
    # hinge arms back to the wall
    for y in (HOLE_Y + .9, HOLE_Y - .9):
        m.box(cx / 2, y, 0, cx, .22, .18, vault_dk)
        m.tube((0, y - .25, 0), (0, y + .25, 0), .1, vault_lt, 12)
    send('vault_door')


# ════════════════════════════════════════════════════════════════════════
# SORT-O-TRON 9000 (the hopper) and the toss pedestal
# ════════════════════════════════════════════════════════════════════════

def sorter():
    body, trim = '2e7bd6', chrome
    # base cabinet
    m.box(0, .45, 0, 1.3, .9, 1.0, body)
    m.box(0, .03, 0, 1.38, .06, 1.08, gunmetal)
    m.box(0, .92, 0, 1.36, .05, 1.06, trim)
    # front panel: porthole showing the churning prizes (filled in Godot), gauges, buttons, lever
    annulus_xy(-.22, .5, .505, .24, .31, trim, 28)
    drum_xy(-.22, .5, .45, .505, .24, gunmetal, 28)
    disc_xy(-.22, .5, .452, .24, '1a1530', 28)
    bolt_ring(-.22, .5, .505, .275, 10, .012, gold, .015)
    for i, (x, c) in enumerate([(.25, red), (.38, lemon), (.51, lime)]):
        m.tube((x, .3, .5), (x, .3, .53), .045, gunmetal, 12)
        with m.lit():
            m.tube((x, .3, .53), (x, .3, .55), .038, c, 12)
    for i, x in enumerate((.28, .48)):
        disc_xy(x, .62, .506, .085, cream, 20)
        annulus_xy(x, .62, .507, .085, .1, trim, 20)
        m.box(x + .02, .64, .51, .012, .07, .004, cherry)
    # coin slots
    m.box(.38, .8, .505, .2, .09, .02, trim)
    m.box(.38, .8, .516, .04, .05, .004, black)
    # side lever
    m.box(.68, .55, 0, .06, .2, .2, gunmetal)
    m.tube((.7, .55, 0), (.82, .95, .15), .025, trim, 8)
    m.dot(.82, .97, .16, .07, red)
    # upper hood with the marquee
    m.box(0, 1.25, -.05, 1.2, .6, .85, body)
    m.box(0, 1.25, .38, 1.1, .5, .02, cab_dk)
    with m.lit():
        m.box(0, 1.25, .395, 1.0, .015, .005, cyan)
        m.box(0, 1.52, .4, 1.14, .025, .01, pink)
        m.box(0, .98, .4, 1.14, .025, .01, pink)
    # the hopper funnel on top
    m.lathe(0, -.05, [(1.55, .3, trim), (1.62, .36, trim), (1.95, .68, '3a91ea'), (2.05, .72, trim), (2.1, .7, trim)], 24)
    m.lathe(0, -.05, [(2.08, .66, '173f7a'), (1.62, .3, '173f7a')], 24)
    # little bulbs around the funnel lip
    with m.lit():
        for k in range(16):
            a = k * tau / 16
            m.dot(cos(a) * .72, 2.06, -.05 + sin(a) * .72, .03, [lemon, pink, cyan, lime][k % 4])
    # output pipe stub on the left side (Godot continues it as a glass tube)
    m.tube((-.65, 1.1, 0), (-.85, 1.1, 0), .11, trim, 14)
    # rivets
    for x in (-.6, .6):
        for y in (.15, .75):
            m.dot(x, y, .505, .015, trim)
    send('sorter')


def pedestal():
    """The toss podium: the next prize pops up in the cradle on top."""
    m.lathe(0, 0, [(0, .42, gunmetal), (.06, .42, gunmetal), (.08, .36, '6b3fd6'), (.85, .3, '6b3fd6'), (.9, .36, chrome),
                   (.98, .36, chrome), (1.02, .3, gunmetal)], 20)
    m.lathe(0, 0, [(1.02, .3, gunmetal), (1.04, .22, chrome), (1.1, .16, chrome), (1.08, .06, '1a1530')], 20)
    with m.lit():
        for y in (.12, .8):
            m.ring_xz(0, y, 0, .37 if y < .5 else .31, .012, pink if y < .5 else cyan, 24, 4)
    # stars around the column
    for k in range(5):
        a = k * tau / 5
        m.dot(cos(a) * .315, .5, sin(a) * .315, .03, lemon)
    send('pedestal')


def toss_rail():
    """Low chrome rail that marks the toss line (6 m long)."""
    for x in [-3 + i for i in range(7)]:
        m.tube((x, 0, 0), (x, .55, 0), .025, chrome, 8)
        m.disc(x, .01, 0, .07, .02, gunmetal, 10)
    m.tube((-3, .55, 0), (3, .55, 0), .03, chrome, 10)
    m.tube((-3, .3, 0), (3, .3, 0), .015, chrome, 8)
    send('toss_rail')


def ticket_machine():
    m.box(0, .5, 0, .34, 1.0, .3, '8d2bd8')
    m.box(0, 1.08, 0, .38, .16, .34, chrome)
    m.box(0, .62, .155, .26, .05, .02, black)
    m.box(0, .3, .155, .22, .25, .01, 'ffd23c')
    with m.lit():
        m.box(0, 1.08, .175, .3, .08, .01, lemon)
        m.box(0, .88, .156, .2, .04, .004, lime)
    send('ticket_machine')


# ════════════════════════════════════════════════════════════════════════
# THE BACKBOARD: frame, starfield, marquee, side towers, ball-return trough.
# Hoops are Godot nodes so they can glow, slide and shuffle.
# ════════════════════════════════════════════════════════════════════════

BOARD_W, BOARD_H, BOARD_Y = 8.4, 3.7, 1.0


def backboard():
    W, H, y0 = BOARD_W, BOARD_H, BOARD_Y
    cy = y0 + H / 2
    # starfield panel
    m.box(0, cy, -.06, W, H, .12, '15103a')
    for k in range(70):
        x, y = rnd(-W / 2 + .2, W / 2 - .2), rnd(y0 + .15, y0 + H - .15)
        with m.lit():
            m.wedge_star(x, y, .002, rnd(.015, .04), pick_star(), .002)
    # checkered frame
    n = 40
    for i in range(n):
        x = -W / 2 + (i + .5) * W / n
        for y in (y0 - .08, y0 + H + .08):
            m.box(x, y, .02, W / n, .16, .14, white if i % 2 else black)
    for j in range(20):
        y = y0 + (j + .5) * H / 20
        for x in (-W / 2 - .08, W / 2 + .08):
            m.box(x, y, .02, .16, H / 20, .14, white if j % 2 else black)
    # side towers with speaker grilles and star caps
    for s in S:
        x = s * (W / 2 + .55)
        m.box(x, 2.3, 0, .9, 4.6, .7, '5a2bc4')
        m.box(x, 2.3, .36, .76, 4.4, .02, '3a1d8a')
        for y in (1.2, 3.2):
            disc_xy(x, y, .37, .28, black, 24)
            annulus_xy(x, y, .375, .28, .32, chrome, 24)
            for r in (.08, .16, .22):
                annulus_xy(x, y, .372, r - .012, r, '2a2a35', 24)
        m.wedge_star(x, 4.85, 0, .45, gold, .15)
        with m.lit():
            m.box(x, 2.3, .38, .05, 4.2, .01, cyan)
    # marquee box over the board (text is a Label3D)
    m.box(0, y0 + H + .6, 0, W * .7, .8, .5, '5a2bc4')
    m.box(0, y0 + H + .6, .26, W * .66, .66, .02, '2a0f5c')
    # ball-return trough under the board
    m.box(0, .35, .35, W + .4, .7, .7, '3a1d8a')
    m.box(0, .72, .35, W + .5, .06, .76, chrome)
    m.box(0, .68, .55, W + .2, .1, .2, '1a1530')
    with m.lit():
        m.box(0, .5, .705, W + .3, .04, .01, pink)
    send('backboard')


def pick_star():
    return rng.choice([white, white, lemon, sky, blush])


def bulb_rail():
    """A strip of 16 marquee bulb sockets (bulbs are instanced in Godot so they can chase)."""
    for i in range(16):
        x = -1.5 + i * .2
        m.tube((x, 0, 0), (x, 0, .04), .035, chrome, 8)
    m.box(0, 0, -.01, 3.25, .1, .02, gunmetal)
    send('bulb_rail')


def ufo():
    """The bonus saucer. The ring opening is at its centre, facing +Z."""
    rows = [(0, -.05, 0, .1, .1), (0, 0, 0, .65, .65), (0, .05, 0, .6, .6), (0, .09, 0, .3, .3), (0, .26, 0, .2, .2), (0, .33, 0, .02, .02)]
    for (x0, y0, z0, r0, _), (x1, y1, z1, r1, _) in zip(rows, rows[1:]):
        for k in range(24):
            a0, a1 = k * tau / 24, (k + 1) * tau / 24
            c = 'c9d3e6' if y1 <= .05 else ('9fe8ff' if y0 >= .09 else steel)
            m.face([(r0 * cos(a0), y0, r0 * sin(a0)), (r1 * cos(a0), y1, r1 * sin(a0)), (r1 * cos(a1), y1, r1 * sin(a1)), (r0 * cos(a1), y0, r0 * sin(a1))], c)
    with m.lit():
        for k in range(12):
            a = k * tau / 12
            m.dot(cos(a) * .64, .0, sin(a) * .64, .04, [lemon, pink, lime][k % 3])
    send('ufo')


# ════════════════════════════════════════════════════════════════════════
# CLAW MACHINE
# ════════════════════════════════════════════════════════════════════════

CLAW_W, CLAW_D, GLASS_Y0, GLASS_Y1 = 1.1, 1.0, 1.0, 2.0


def claw_cabinet(variant=0):
    body = ['ff4f9a', '3fb8ff', 'a66bff'][variant]
    dark = tint(body, .55)
    W, D = CLAW_W, CLAW_D
    # base cabinet
    m.box(0, .5, 0, W, 1.0, D, body)
    m.box(0, .04, 0, W + .06, .08, D + .06, gunmetal)
    for s in S:
        m.box(s * W / 2, .5, 0, .02, .92, D * .9, dark)
    # control deck jutting forward
    m.box(0, .88, D / 2 + .14, W * .9, .14, .3, dark)
    m.box(0, .955, D / 2 + .14, W * .86, .01, .26, cab_dk)
    m.tube((-.2, .96, D / 2 + .14), (-.2, 1.06, D / 2 + .14), .012, chrome, 8)
    m.dot(-.2, 1.08, D / 2 + .14, .035, red)
    with m.lit():
        m.tube((.18, .96, D / 2 + .14), (.18, .99, D / 2 + .14), .05, lemon, 14)
    # prize door and coin slots
    m.box(-.28, .45, D / 2 + .005, .32, .32, .01, black)
    m.box(-.28, .45, D / 2 + .012, .28, .28, .004, '2a2a35')
    m.box(-.28, .64, D / 2 + .01, .34, .04, .01, chrome)
    for x in (.18, .34):
        m.box(x, .58, D / 2 + .01, .12, .16, .02, chrome)
        m.box(x, .6, D / 2 + .022, .02, .06, .004, black)
    with m.lit():
        m.box(0, .78, D / 2 + .007, W * .9, .03, .006, lemon)
    # glass box frame (panes are Godot glass)
    for sx in S:
        for sz in S:
            m.box(sx * (W / 2 - .03), (GLASS_Y0 + GLASS_Y1) / 2, sz * (D / 2 - .03), .06, GLASS_Y1 - GLASS_Y0, .06, chrome)
    m.box(0, GLASS_Y0 + .01, 0, W, .02, D, '3a3448')
    # inner prize floor (raised in the back) and the drop chute at front-left
    m.box(.1, GLASS_Y0 + .03, -.05, W - .3, .04, D - .2, '5a5070')
    m.box(-W / 2 + .2, GLASS_Y0 + .14, D / 2 - .2, .32, .24, .02, 'cfefff')
    m.box(-W / 2 + .2, GLASS_Y0 + .14, D / 2 - .36, .32, .24, .02, 'cfefff')
    m.box(-W / 2 + .36, GLASS_Y0 + .14, D / 2 - .28, .02, .24, .16, 'cfefff')
    # top box with gantry rails
    m.box(0, GLASS_Y1 + .05, 0, W, .1, D, dark)
    for sx in S:
        m.box(sx * (W / 2 - .08), GLASS_Y1 - .04, 0, .04, .04, D - .1, steel)
    # marquee
    m.box(0, GLASS_Y1 + .32, .05, W + .04, .44, D * .6, body)
    m.box(0, GLASS_Y1 + .32, .05 + D * .3 + .01, W - .06, .36, .02, cab_dk)
    with m.lit():
        for k in range(11):
            m.dot(-W / 2 + .06 + k * (W - .12) / 10, GLASS_Y1 + .56, .05 + D * .3, .025, [lemon, white][k % 2])
            m.dot(-W / 2 + .06 + k * (W - .12) / 10, GLASS_Y1 + .1, .05 + D * .3, .025, [white, lemon][k % 2])
    send('claw_cabinet_%d' % variant)


def claw_parts():
    # trolley that slides on the gantry rails
    m.box(0, 0, 0, CLAW_W - .1, .05, .1, steel)
    m.box(0, -.03, 0, .16, .08, .16, gunmetal)
    send('claw_trolley')
    # the claw head (hangs below the trolley on a cable drawn in Godot)
    m.lathe(0, 0, [(0, .05, chrome), (.02, .065, chrome), (.08, .065, gold), (.11, .04, chrome), (.13, .015, steel)], 14)
    m.ring_xz(0, .05, 0, .066, .008, gold, 14, 3)
    send('claw_head')
    # one finger, pivot at the top; it points down and curls inward toward -X
    pts = [(0, 0, 0), (.02, -.06, 0), (.035, -.13, 0), (.02, -.19, 0), (-.015, -.22, 0)]
    m.strand(pts, .011, chrome)
    m.dot(-.018, -.225, 0, .016, chrome)
    m.dot(0, 0, 0, .016, gold)
    send('claw_finger')


# ════════════════════════════════════════════════════════════════════════
# ARCADE CABINETS, PINBALL
# ════════════════════════════════════════════════════════════════════════

def arcade_cabinet(variant=0):
    side = ['ff3b8f', '22c7e8', '8b4dff', 'ffb020'][variant]
    art = [('ffd23c', '22c7e8'), ('ff3b8f', 'ffe45c'), ('3fe0a0', 'ff6fb1'), ('ff3b5c', '8b4dff')][variant]
    W, D = .72, .8
    for s in S:
        x = s * W / 2
        prof = [(-D / 2, 0), (D / 2, 0), (D / 2, .82), (D / 2 - .18, 1.0), (D / 2 - .05, 1.42), (D / 2 - .12, 1.9), (-D / 2, 1.9)]
        pts = [(z, y) for z, y in prof]
        verts = [(x, y, z) for z, y in pts]
        m.face(verts if s > 0 else verts[::-1], side)
        # side art: diagonal stripes and a star
        for k in range(3):
            y = .3 + k * .14
            m.face([(x + s * .002, y, -D / 2 + .05), (x + s * .002, y + .05, -D / 2 + .05), (x + s * .002, y + .4, D / 2 - .1), (x + s * .002, y + .35, D / 2 - .1)][::s], art[k % 2])
    # back, top, front panels
    m.box(0, .95, -D / 2 + .01, W, 1.9, .02, tint(side, .5))
    m.box(0, 1.9, -.06, W, .02, D * .85, tint(side, .5))
    m.box(0, .41, D / 2 - .01, W - .04, .82, .02, cab_dk)
    m.box(0, .3, D / 2 + .005, .3, .22, .01, black)
    for x in (-.06, .06):
        m.box(x, .34, D / 2 + .012, .06, .09, .006, red)
    # control panel
    m.face([(-W / 2, .82, D / 2), (W / 2, .82, D / 2), (W / 2, 1.0, D / 2 - .18), (-W / 2, 1.0, D / 2 - .18)], cab_dk)
    m.tube((-.15, .92, D / 2 - .09), (-.15, 1.02, D / 2 - .07), .01, chrome, 6)
    m.dot(-.15, 1.03, D / 2 - .065, .03, red)
    for i, c in enumerate([lemon, cyan, lime, pink]):
        m.tube((.04 + (i % 2) * .09, .92 - (i // 2) * .02, D / 2 - .1 + (i // 2) * .05), (.04 + (i % 2) * .09, .94 - (i // 2) * .02, D / 2 - .1 + (i // 2) * .05), .025, c, 10)
    # screen bezel (screen itself is a Godot quad at y 1.2, z D/2-.13, tilted back)
    m.face([(-W / 2, 1.0, D / 2 - .18), (W / 2, 1.0, D / 2 - .18), (W / 2, 1.42, D / 2 - .05), (-W / 2, 1.42, D / 2 - .05)], '0f0c1c')
    # marquee
    m.face([(-W / 2, 1.42, D / 2 - .05), (W / 2, 1.42, D / 2 - .05), (W / 2, 1.9, D / 2 - .12), (-W / 2, 1.9, D / 2 - .12)], cab_dk)
    with m.lit():
        m.face([(-W / 2 + .04, 1.6, D / 2 - .08), (W / 2 - .04, 1.6, D / 2 - .08), (W / 2 - .04, 1.84, D / 2 - .11), (-W / 2 + .04, 1.84, D / 2 - .11)], art[0])
    send('arcade_cabinet_%d' % variant)


def pinball():
    L, W = 1.4, .7
    for sx in S:
        for z in (-L / 2 + .08, L / 2 - .08):
            m.tube((sx * (W / 2 - .05), 0, z), (sx * (W / 2 - .05), .8 + (.08 if z < 0 else 0), z), .025, chrome, 8)
    # tilted playfield box
    def tilt(x, y, z):
        return (x, y + .8 + (-z / L + .5) * .12, z)
    for s in S:
        m.face([tilt(s * W / 2, 0, -L / 2), tilt(s * W / 2, 0, L / 2), tilt(s * W / 2, .14, L / 2), tilt(s * W / 2, .14, -L / 2)][::s], 'e03a8a')
    m.face([tilt(-W / 2, 0, L / 2), tilt(W / 2, 0, L / 2), tilt(W / 2, .14, L / 2), tilt(-W / 2, .14, L / 2)], 'b02670')
    m.face([tilt(-W / 2 + .03, .1, L / 2 - .03), tilt(W / 2 - .03, .1, L / 2 - .03), tilt(W / 2 - .03, .1, -L / 2 + .03), tilt(-W / 2 + .03, .1, -L / 2 + .03)], '1d2a7a')
    for k in range(5):
        x, z = rnd(-.22, .22), rnd(-.5, .2)
        p = tilt(x, .1, z)
        m.tube(p, (p[0], p[1] + .05, p[2]), .045, [red, cyan, lemon][k % 3], 12)
    for s in S:
        p = tilt(s * .1, .11, .5)
        m.box(p[0], p[1], p[2], .12, .02, .03, lemon)
    # backbox
    m.box(0, 1.25, -L / 2 + .04, W, .8, .12, 'b02670')
    m.box(0, 1.27, -L / 2 + .105, W - .06, .66, .01, '1a1530')
    with m.lit():
        m.box(0, 1.27, -L / 2 + .11, W - .14, .5, .004, 'ff6fb1')
        for k in range(6):
            m.dot(-W / 2 + .07 + k * (W - .14) / 5, 1.62, -L / 2 + .11, .02, lemon)
    send('pinball')


# ════════════════════════════════════════════════════════════════════════
# PRIZE COUNTER + TIX-E
# ════════════════════════════════════════════════════════════════════════

def prize_counter():
    """Counter (3.4 x 1.0) with a glass display top (glass in Godot) and a prize wall behind."""
    W, D = 3.4, .75
    m.box(0, .45, 0, W, .9, D, '6b3fd6')
    m.box(0, .03, 0, W + .06, .06, D + .06, gunmetal)
    for k in range(8):
        x = -W / 2 + .2 + k * (W - .4) / 7
        m.wedge_star(x, .5, D / 2 + .002, .08, [lemon, pink, cyan, lime][k % 4], .006)
    with m.lit():
        m.box(0, .84, D / 2 + .004, W - .1, .03, .006, cyan)
        m.box(0, .16, D / 2 + .004, W - .1, .03, .006, pink)
    # glass case frame
    for sx in S:
        for sz in S:
            m.box(sx * (W / 2 - .02), 1.12, sz * (D / 2 - .02), .04, .44, .04, chrome)
    m.box(0, .91, 0, W, .02, D, chrome)
    m.box(0, 1.34, 0, W, .02, D, chrome)
    m.box(0, .93, 0, W - .06, .02, D - .06, '2a1d4a')
    # ticket register at one end
    m.box(1.25, 1.48, 0, .42, .26, .36, '2e7bd6')
    m.box(1.25, 1.5, .18, .34, .14, .01, '0f2244')
    with m.lit():
        m.box(1.25, 1.52, .186, .3, .06, .004, lime)
    # service bell
    m.disc(-1.3, 1.36, .1, .07, .02, gunmetal, 14)
    m.lathe(-1.3, .1, [(1.37, .06, gold), (1.42, .05, gold), (1.45, .02, gold), (1.46, .001, gold)], 14)
    send('prize_counter')
    # prize wall behind (shelves get real prizes in Godot)
    W2, H2 = 3.6, 2.8
    m.box(0, H2 / 2, -.12, W2, H2, .06, 'ffd8ec')
    for i in range(int(W2 / .1)):
        for j in range(int(H2 / .1)):
            if (i + j) % 2 == 0:
                m.box(-W2 / 2 + .05 + i * .1, .05 + j * .1, -.088, .012, .012, .002, 'f0b8d4')
    for y in (.5, 1.1, 1.7, 2.3):
        m.box(0, y, 0, W2, .04, .26, white)
        m.box(0, y - .03, .12, W2, .02, .02, cherry)
    for s in S:
        m.box(s * W2 / 2, H2 / 2, 0, .06, H2, .3, '6b3fd6')
    m.box(0, H2 + .1, 0, W2 + .1, .2, .32, '6b3fd6')
    send('prize_wall')


def tixe():
    """TIX-E, the vault's ticket robot. Body, head (CRT; the face is a Godot screen), arm."""
    shell, accent = 'f4f6fb', 'ff3b5c'
    # wheeled base
    m.lathe(0, 0, [(0, .22, gunmetal), (.06, .24, gunmetal), (.1, .2, black)], 18)
    for s in S:
        m.tube((s * .2, .08, 0), (s * .26, .08, 0), .08, black, 14)
        m.tube((s * .26, .08, 0), (s * .27, .08, 0), .05, chrome, 12)
    # torso
    m.lathe(0, 0, [(.1, .14, chrome), (.16, .2, shell), (.55, .24, shell), (.62, .22, shell), (.66, .16, chrome)], 18)
    m.box(0, .4, .2, .22, .18, .04, accent)
    m.box(0, .42, .225, .16, .06, .01, black)
    with m.lit():
        for i in range(4):
            m.box(-.06 + i * .04, .42, .231, .025, .03, .004, [lime, lemon, cyan, pink][i])
    # ticket slot in the chest
    m.box(0, .3, .22, .12, .02, .02, black)
    # bow tie
    for s in S:
        m.poly([(0, .62), (s * .07, .65), (s * .07, .59)], .2, accent, .02)
    m.dot(0, .62, .21, .02, cherry)
    # neck
    m.tube((0, .66, 0), (0, .72, 0), .05, chrome, 10)
    send('tixe_body')
    # CRT head: chunky TV, screen recess facing +Z
    m.rounded(0, .17, 0, .4, .32, .32, 'f9d74c', .35)
    m.box(0, .17, .15, .32, .24, .04, '1a1530')
    m.box(0, .02, 0, .2, .04, .2, chrome)
    for s in S:
        m.tube((s * .2, .2, 0), (s * .24, .2, 0), .04, chrome, 10)
        m.dot(s * .25, .2, 0, .035, accent)
    m.tube((-.08, .32, 0), (-.14, .45, -.02), .008, chrome, 5)
    m.tube((.08, .32, 0), (.15, .44, .02), .008, chrome, 5)
    with m.lit():
        m.dot(-.14, .46, -.02, .025, lime)
        m.dot(.15, .45, .02, .025, pink)
    for k in range(4):
        m.box(.12, .055 + k * .02, .162, .06, .008, .004, gunmetal)
    send('tixe_head')
    # arm: shoulder pivot at origin, hangs down; claw hand at the end
    m.dot(0, 0, 0, .05, chrome)
    m.strand([(0, 0, 0), (.01, -.14, .02), (.02, -.28, .06)], .03, chrome)
    m.ball(.02, -.32, .07, .08, .07, .08, accent, 8, 4)
    for s in S:
        m.strand([(.02 + s * .025, -.34, .07), (.02 + s * .035, -.4, .09)], .01, gunmetal)
    send('tixe_arm')


# ════════════════════════════════════════════════════════════════════════
# DISPLAY CASES (where sorted prizes land), PRIZE BINS, STANCHIONS
# ════════════════════════════════════════════════════════════════════════

CASE_W, CASE_H, CASE_D, SHELVES = 1.9, 2.7, .6, 5


def display_case():
    W, H, D = CASE_W, CASE_H, CASE_D
    frame = '2a2148'
    m.box(0, H / 2, -D / 2 + .02, W, H, .04, '120d24')
    for s in S:
        m.box(s * (W / 2 - .03), H / 2, 0, .06, H, D, frame)
        with m.lit():
            m.box(s * (W / 2 - .002), H / 2, D / 2 - .03, .006, H - .1, .02, white)
    m.box(0, .08, 0, W, .16, D, frame)
    m.box(0, H + .12, 0, W + .06, .24, D + .04, frame)
    sh = (H - .3) / SHELVES
    for i in range(SHELVES + 1):
        y = .16 + i * sh
        m.box(0, y, 0, W - .12, .03, D - .04, chrome)
        if i < SHELVES:
            m.box(0, y + .02, D / 2 - .04, W - .12, .03, .01, gold)
    # chute inlet on top (the pneumatic tube arrives here)
    m.tube((0, H + .24, -.05), (0, H + .42, -.05), .14, chrome, 16)
    send('display_case')


def prize_bin():
    """A big tipped-over prize barrel the heaps spill out of."""
    # lying on its side along X, open end facing +X
    for k in range(20):
        a0, a1 = k * tau / 20, (k + 1) * tau / 20
        c = ['ff3b8f', 'ffd23c'][(k // 2) % 2]
        m.face([(-.5, .45 + .45 * sin(a0), .45 * cos(a0)), (.5, .45 + .45 * sin(a0), .45 * cos(a0)),
                (.5, .45 + .45 * sin(a1), .45 * cos(a1)), (-.5, .45 + .45 * sin(a1), .45 * cos(a1))], c)
    disc_x = [(-.5, .45 + .45 * sin(k * tau / 20), .45 * cos(k * tau / 20)) for k in range(20)]
    m.face(disc_x[::-1], '6b3fd6')
    for x in (-.45, .45):
        for k in range(20):
            a0, a1 = k * tau / 20, (k + 1) * tau / 20
            m.face([(x - .03, .45 + .47 * sin(a0), .47 * cos(a0)), (x + .03, .45 + .47 * sin(a0), .47 * cos(a0)),
                    (x + .03, .45 + .47 * sin(a1), .47 * cos(a1)), (x - .03, .45 + .47 * sin(a1), .47 * cos(a1))], chrome)
    for k in range(4):
        m.wedge_star(-.1 + k * .1 - .15, .62, .46, .06, white, .005) if k < 3 else None
    send('prize_bin')


def stanchion():
    m.disc(0, .015, 0, .16, .03, chrome, 16)
    m.tube((0, .03, 0), (0, .95, 0), .025, chrome, 10)
    m.dot(0, .98, 0, .045, gold)
    send('stanchion')


def crt_bank():
    """A stack of old TVs for the corner (screens are Godot quads)."""
    for (x, y, z, w, h, c) in [(-.42, .3, 0, .6, .5, '5b5a6e'), (.32, .28, .02, .56, .46, 'c9a46a'), (-.1, .8, 0, .66, .52, '7a6a5a'),
                               (.5, .74, -.02, .46, .4, '5b5a6e'), (.2, 1.24, 0, .52, .42, 'c9a46a')]:
        m.box(x, y, z, w, h, .48, c)
        m.box(x, y, z + .245, w * .82, h * .78, .02, '0d0b16')
        m.box(x + w * .36, y - h * .25, z + .25, .04, .04, .02, chrome)
    send('crt_bank')


def run(which):
    fns = [vault_wall, vault_door, sorter, pedestal, toss_rail, ticket_machine, backboard, bulb_rail, ufo,
           claw_parts, pinball, prize_counter, tixe, display_case, prize_bin, stanchion, crt_bank]
    for fn in fns:
        if 'all' in which or 'props' in which or fn.__name__ in which:
            fn()
    if 'all' in which or 'props' in which or 'claw_cabinet' in which:
        for v in range(3):
            claw_cabinet(v)
    if 'all' in which or 'props' in which or 'arcade_cabinet' in which:
        for v in range(4):
            arcade_cabinet(v)
