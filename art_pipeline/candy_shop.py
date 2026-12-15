"""Blender 3.6+ candy workshop. Dimensions in mm, Z-up, single-surface meshes.
Run blender -b --factory-startup -P art_pipeline/candy_shop.py then reimport in
Godot and run tests/candy_art.tscn -- --icons to update all matching labels.
"""
from math import atan2, cos, sin, pi, tau, hypot, floor
from pathlib import Path
from random import Random
import struct
import zlib
import bpy

ROOT = Path(__file__).resolve().parents[1]
TEX = ROOT / 'assets/textures/candies'
OUT = ROOT / 'assets/models/candies'
INK, ICE, WHITE, CREAM = '351537', 'c8eeff', 'fffdf3', 'ffeaad'
PINK, RED, ORANGE, GOLD = 'ff5187', 'df214a', 'ff8034', 'ffbf30'
MINT, LIME, BLUE, GRAPE = '32e7a2', 'bbfa43', '4095ff', '953df4'
COLORS = {}


def rgb(c):
    if isinstance(c, tuple):
        return c
    if c not in COLORS:
        COLORS[c] = tuple(bytes.fromhex(c))
    return COLORS[c]


def mix(a, b, t):
    t = max(0, min(1, t))
    return tuple(round(x + (y-x)*t) for x, y in zip(rgb(a), rgb(b)))


def step(t, n=6):
    return round(t*n)/n


def star(x, y, r):
    return abs(x/r)**0.55 + abs(y/r)**0.55 < 1


def dots(x, y, marks):
    return any(((x-a)/rx)**2+((y-b)/ry)**2 <= 1 for a,b,rx,ry in marks)


def jelly(x, y, c, edge, r=None):
    # Deep fruit skin, bright translucent lower rim and an offset window glint.
    if r is None:
        r = hypot(x,y)
    c = mix(c, edge, step((r-.47)*1.85, 9))
    if .72 < r < .78 and y < -.35 and -.64 < x < .56:
        c = mix(c, CREAM, .42)
    if dots(x,y,[(-.48,.52,.155,.094),(-.25,.65,.052,.052)]):
        return WHITE
    return c


def png(name, paint, palette):
    # Atlas: 128x112 face, then a strip of 16 solid swatches for edges and details.
    def chunk(tag, payload):
        return struct.pack('>I', len(payload))+tag+payload+struct.pack('>I', zlib.crc32(tag+payload))
    data = bytearray()
    for j in range(128):
        data.append(0)
        for i in range(128):
            if j < 112:
                c = paint((i-63.5)/63.5, (55.5-j)/55.5)
            else:
                c = palette[min(i//8,len(palette)-1)]
            data.extend(rgb(c))
    path = TEX / (name+'.png')
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',128,128,8,2,0,0,0))
                     +chunk(b'IDAT',zlib.compress(data,9))+chunk(b'IEND',b''))
    return path


def uv(x, y):
    return ((64+min(63.5,max(-63.5,x*63.5)))/128,(72+min(55.5,max(-55.5,y*55.5)))/128)


class Sweet:
    def __init__(self):
        self.verts, self.faces, self.uvs, self.smooth = [], [], [], []

    def face(self, indices, paint, smooth=False):
        indices = list(indices)
        self.faces.append(indices)
        self.smooth.append(smooth)
        if callable(paint):
            self.uvs.extend(uv(*paint(*self.verts[i])) for i in indices)
        elif isinstance(paint, int):
            self.uvs.extend([((paint+.5)/16, .0625)]*len(indices))
        else:
            self.uvs.extend(uv(*p) for p in paint)

    def loft(self, rows, paint, side=None, smooth=True, bottom=None, top=None):
        # Each profile is wound counterclockwise when seen from the final cap.
        n, first = len(rows[0]), len(self.verts)
        for row in rows:
            self.verts.extend(row)
        self.face(reversed(range(first,first+n)),paint if bottom is None else bottom)
        for k in range(len(rows)-1):
            for j in range(n):
                a = first+k*n+j
                b = first+k*n+(j+1)%n
                fill = side(k,j) if side else paint
                self.face([a,b,b+n,a+n],fill,smooth)
        end = first+(len(rows)-1)*n
        self.face(range(end,end+n),paint if top is None else top)

    def wheel(self, n, profile, paint, **kw):
        rows = [[(r*cos(i*tau/n),r*sin(i*tau/n),z) for i in range(n)] for z,r in profile]
        self.loft(rows,paint,**kw)

    def rod(self, a, b, r, paint, n=8):
        x,y,z = (b[i]-a[i] for i in range(3))
        u = atan2(y,x)
        v = atan2(z,hypot(x,y))
        rows = []
        for X,Y,Z in (a,b):
            rows.append([(X-r*(sin(u)*cos(t)+cos(u)*sin(v)*sin(t)),
                          Y+r*(cos(u)*cos(t)-sin(u)*sin(v)*sin(t)),
                          Z+r*cos(v)*sin(t)) for t in angles(n)])
        self.loft(rows,paint)

    def bake(self, name, paint, palette, rough=.39, metal=0):
        path = png(name,paint,palette)
        mesh = bpy.data.meshes.new(name)
        base = min(p[2] for p in self.verts)
        mesh.from_pydata([(x*.001,y*.001,(z-base)*.001) for x,y,z in self.verts],[],self.faces)
        mesh.update()
        assert not mesh.validate(), name
        layer = mesh.uv_layers.new()
        for loop,xy in zip(layer.data,self.uvs):
            loop.uv = xy
        for p,s in zip(mesh.polygons,self.smooth):
            p.use_smooth = s
        obj = bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        mat = bpy.data.materials.new('Sugar / '+name)
        mat.use_nodes = True
        # Foil fins are single sheets. Closed pieces only need front faces.
        mat.use_backface_culling = name not in ('snockers','golden_king','astro_crunch')
        nodes = mat.node_tree.nodes
        bs = nodes.get('Principled BSDF')
        bs.inputs['Roughness'].default_value = rough
        bs.inputs['Metallic'].default_value = metal
        tex = nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images.load(str(path))
        tex.image.pack()
        tex.location = (-600,250)
        tex.interpolation = 'Closest'
        mat.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        mesh.materials.append(mat)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',
                                  use_selection=True,export_animations=False,export_cameras=False)
        print(name, len(mesh.loop_triangles), 'triangles')
        return obj


def angles(n):
    return [tau*i/n for i in range(n)]


def flat(w,h):
    return lambda x,y,z: (x/w,y/h)


def band(k,j,n,levels):
    return [(2*t/n-1,levels[i]) for t,i in [(j,k),(j+1,k),(j+1,k+1),(j,k+1)]]


# Letterforms are deliberately coarse to withstand the room's pixel filter.
FONT = dict(A='0E11111F111111',B='1E11111E11111E',C='0F10101010100F',D='1E11111111111E',
            E='1F10101E10101F',F='1F10101E101010',G='0F10101711110E',H='1111111F111111',
            I='0E04040404040E',K='11121418141211',L='1010101010101F',N='11191915131311',
            O='0E11111111110E',P='1E11111E101010',R='1E11111E141211',S='0F10100E01011E',
            T='1F040404040404',U='1111111111110E',Y='11110A04040404',Z='1F01020408101F')


def letters(word, w, h, slant=0):
    pixels = set()
    for i,letter in enumerate(word):
        for j,row in enumerate(bytes.fromhex(FONT[letter])):
            for k in range(5):
                if row & (16>>k):
                    pixels.add((6*i+k,j))
    def sample(x,y):
        return (floor(((x-slant*y)/w+.5)*(6*len(word)-1)),floor((.5-y/h)*7)) in pixels
    return sample


def bars(name, word, base, deep, foil, shine, accent, length, width, height):
    mesh = Sweet()
    # A folded foil pillow with pinched shoulders, crisp seams and a sawtooth cut.
    section = [(-.82,-1),(.82,-1),(1,-.62),(1,.58),(.82,1),(-.82,1),(-1,.58),(-1,-.62)]
    rows = [[(x*length,y*width*w,z*h*height+height) for y,z in section]
            for x,w,h in [(-.84,.82,.14),(-.73,1,1),(.73,1,1),(.84,.82,.14)]]
    mesh.loft(rows,flat(length,width),side=lambda k,j: (0 if j in [2,6] else flat(length,width)),
              smooth=False,bottom=0,top=0)
    for sign in [-1,1]:
        # Fluted flat foil ends.
        for j in range(8):
            def edge(i,x,z):
                return (x*sign*length, (i/4-1)*width*(.84 if x<.9 else 1),height+z+(i%2)*1.25)
            a,b=.826,1.0
            strip=[edge(j,a,1),edge(j,b-.028*(j%2),1),edge(j+1,b-.028*((j+1)%2),1),edge(j+1,a,1)]
            if sign < 0:
                strip.reverse()
            start=len(mesh.verts)
            mesh.verts.extend(strip)
            mesh.face(range(start,start+4),2+j%2)
    logo = letters(word,1.12,.49,.058)
    def wrapper(x,y):
        h = y-.09*x
        c = mix(base,deep,step(.18-.32*y+.29*sin(y*9)+.16*cos(x*23)))
        if abs(x)>.69:
            c = shine if abs(x)<.728 else foil
        elif word=='SNOCKERS':
            if abs(h)<.426:
                c = 'fff0c3' if abs(h)<.32 else ('da273e' if abs(h)<.39 else 'ffbf56')
            if logo(x-.017,h+.047): c='fe7862'
            if logo(x,h): c='351c48'
        elif word=='ASTRO':
            if abs(h+.21)<.025 or (-.33<h<-.27 and x<.18): c='5df7fb'
            if abs(h)<.36: c=mix(c,'272068',.62)
            if logo(x-.035,h+.083): c='261349'
            if logo(x-.018,h+.043): c='ff4278'
            if logo(x,h): c=WHITE if h>-.06 else '8deafa'
        else:
            if abs(h)<.41 and abs(x)+abs(h)*.28<.68:
                c = '601338' if abs(h)<.33 else 'a73731'
            if logo(x-.018,h+.048): c='230f2a'
            if logo(x,h): c=CREAM if h>-.024 else GOLD
            if abs(x)<.155 and .39<h<.69 and h<.49+.23*abs(cos(x*20)):
                c = '811d34'
        if .67<abs(y)<.717 and abs(x)<.69: c=accent
        if abs(x)<.68 and .44<abs(y)<.66 and abs(x)>.17:
            if star((x+.07)% .26-.13,(abs(y)-.55)*.52,.059): c=shine
        if .78<abs(y)<.825: c=mix(c,WHITE,.4)
        return c
    return mesh.bake(name,wrapper,[deep,foil,shine,mix(foil,deep,.38)],.43,.09)

def cup():
    mesh = Sweet()
    rows=[]
    for z,r,frill in [(0,46,1.7),(27,55,4),(29,50,2),(33,46,0)]:
        rows.append([((r+frill*(i%2))*cos(t),(r+frill*(i%2))*sin(t),z)
                     for i,t in enumerate(angles(28))])
    def icing(x,y):
        r=hypot(x,y)
        c=mix('9c4731','471529',step(r**1.6*.95))
        if .82<r<.88: c='c2663d' if y>0 else '5a2022'
        if .70<r<.73: c='521c27'
        # Pumpkin ganache stamp.
        if -.09<x-.16*y<.05 and .28<y<.59: c=GOLD
        if dots(x,y,[(0,0,.32,.46),(-.27,0,.29,.41),(.27,0,.29,.41)]):
            c=mix(ORANGE,GOLD,step(.55+y-.15*cos(19*x)))
            if abs(abs(x)-.222)<(.265-y)*.70 and .055<y<.29: c='41162a'
            if abs(x)<.345 and -.306+1.42*x*x<y<-.11+.64*x*x and not (0<x<.10 and y>-.21):
                c='41162a'
        return c
    mesh.loft(rows,flat(48,48),side=lambda k,j:[j%2, j%2+2,4][k],
              bottom=0,smooth=False)
    return mesh.bake('pb_cup',icing,['f14f0e','ac2716','ffaf1a','ff7817','742a22'],.51)


def twisted_ends(mesh,start,end,w,h,z,palette=0):
    for sign in [-1,1]:
        rows=[]
        for k,(x,s) in enumerate([(start,.23),(end,1)]):
            row=[]
            for i,a in enumerate(angles(8)):
                t=a+sign*k*.74
                y=cos(t)*w*s
                row.append((sign*(x-(2*(i%2) if k==1 else 0)),y,
                            z+sin(t)*h*s+(i%2-.5)*4*s))
            rows.append(row if sign>0 else row[::-1])
        mesh.loft(rows,palette+1,side=lambda k,j:palette+(1+j%3),smooth=False)


def disc(name):
    mesh = Sweet()
    mint = name=='mint_disc'
    coin = name=='gold_coin'
    pop = name=='lollipop'
    R = 45 if coin else (43 if pop else (36 if mint else 34))
    H = 18 if coin else (22 if pop else 25)
    if pop:
        mesh.rod((-117,0,11),(-35,0,11),4.1,0,6)
        mesh.rod((-56,0,11),(-41,0,11),4.8,1,6)

        palette = [WHITE,PINK,CREAM]
    elif mint or not coin:
        twisted_ends(mesh,R-2,66,26,9,H*.5)
        palette = (['087175','abffe8','16b18f','50eac1'] if mint else
                   ['b04d17','ffaf0c','ffe887','ef721a'])
    else:
        palette=['ffe583','cc601a','ffb713']
    def face(x,y):
        r=hypot(x,y)
        a=atan2(y,x)/tau
        if coin:
            c = mix('ffcf31','f78313',step(.4+.44*sin(8*(y-.45*x))))
            if r>.91: c=CREAM
            elif r>.836: c='ba500e'
            elif r>.70: c=CREAM if (a*24)%1<.48 else GOLD
            elif .63<r<.695: c='c9660d'
            # Stamped goblin bat with two tiny glints in the metal.
            u=abs(x)
            if ((u<.18 and -.32+u*1.32<y<.1+u*.9)
                or (.12<u<.58 and -.17+u*.37+.08*abs(sin(u*16))<y<.35-1.7*(u-.4)**2)):
                c='9d420f'
                if abs(u-.082)<.045 and abs(y-.015)<.044: c=CREAM
            if star(x+.55,y-.52,.19) or star(x-.46,y+.58,.12): c=WHITE
            return c
        if pop:
            # One continuous coiled ribbon with contrasting fruit stripes.
            t=(r*1.83-a)%1
            c=['ef175a','ff518b','fff5cd','ff9f23','ffdf44','fffacd','2fefcc','0bb5da','9c51fa','ff99dc'][int(t*10)]
            if t<.043: c='cd2656'
            if .116<t<.164: c='ff9eb8'
            if r<.095: c='ff4085'
            if r>.929: c='ec2362'
            return jelly(x,y,c,'9a1763',r*.82)
        if mint:
            t=((a+.16*r*r)*8)%1
            c='fff4db' if t<.48 else ('138684' if t<.58 else '21dfac')
            if .26<t<.34 and r<.82: c='ff6e77'
            if r<.115: c=WHITE
            if r>.87: c='18c7ab'
            return jelly(x,y,c,'168677',r*.92)
        c=mix('ff9418','ffdc47',step(.4+.45*cos(12*r)))
        if .60<r<.66: c='df6412'
        if .53<r<.58: c='fff387'
        if star(x-.03,y,.39): c='fffbb9'
        return jelly(x,y,c,'a33111',r)
    profile=[(0,R*.84),(H*.21,R*.97),(H*.64,R),(H*.9,R*.91),(H,R*.72)]
    if coin:
        profile=[(0,R*.94),(3,R),(15,R),(18,R*.94),(16,R*.84)]
    mesh.wheel(18 if coin else 14,profile,flat(R,R),
               side=(lambda k,j: j%2 if k==1 else flat(R,R)) if coin else None)
    if pop:
        mesh.verts=[(x+37,y,z) for x,y,z in mesh.verts]
    return mesh.bake(name,face,palette,.36 if not coin else .42,.32 if coin else 0)


def silhouette(name,outline,depth,shader,palette,side,rough=.44):
    mesh=Sweet()
    # Front and back share the same decoration, including when tossed.
    profile=[(0,.73),(.24,.97),(.66,1),(.91,.91),(1,.69)]
    rows=[[(x*s,y*s,z*depth) for x,y in outline] for z,s in profile]
    uvmap=flat(max(abs(x) for x,y in outline),max(abs(y) for x,y in outline))
    def wall(k,j):
        return side(k,j) if k<2 else uvmap
    mesh.loft(rows,uvmap,side=wall)
    return mesh.bake(name,shader,palette,rough)


def corn():
    def paint(x,y):
        t=y+.08*x*x
        c='ffca21' if t<-.39 else ('ff7126' if t<.25 else 'fff2d2')
        if -.39<t<-.325: c='ff9626'
        if .2<t<.25: c='ffb452'
        if abs(x)<.67 and -.66<y<-.58: c='ffe066'
        if -.23<y<.21 and -.47+.31*y<x<-.34+.31*y: c='ffb866'
        if dots(x,y,[(-.19,.57,.084,.116),(-.54,-.37,.06,.052)]): c=WHITE
        return c
    outline=[(-35,-35),(-23,-42),(22,-42),(35,-36),(39,-24),(34,-9),(12,35),(6,42),(-6,42),(-13,35),(-34,-9),(-39,-24)]
    return silhouette('candy_corn',outline,65,paint,[GOLD],lambda k,j:flat(39,42))


def character(ghost):
    if ghost:
        outline=[(-42,-45),(-35,-51),(-13,-43),(-6,-51),(5,-52),(15,-44),
                 (39,-48),(43,-37),(37,-14),(47,-6),(48,8),(38,9),(36,25),(28,40),
                 (15,49),(0,52),(-15,49),(-28,40),(-36,24),(-38,7),(-48,8),(-47,-7),(-37,-16)]
        name='boo_mallow'
        palette=['c797d0','edcef4']
    else:
        outline=[(-26,-43),(-19,-48),(19,-48),(26,-43),(27,-26),(39,-21),(45,-8),(46,13),
                 (39,30),(25,43),(0,48),(-25,43),(-39,30),(-46,13),(-45,-8),(-39,-21),(-27,-26)]
        name='sour_skull'
        palette=['59198e','9531ed']
    def paint(x,y):
        u=abs(x)
        if ghost:
            y += .09
            c=mix('fbedde','dbbcf1',step((hypot(x,y)-.51)*1.65))
            if .31<y<.7 and -.41<x<-.1 and .53<hypot(x,y)<.61: c=WHITE
            if dots(u,y,[(.44,-.145,.134,.071)]): c='ff8b9f'
            if dots(u,y,[(.29,.074,.098,.144)]): c=INK
            if dots(x,y,[(-.324,.123,.033,.04),(.26,.123,.033,.04)]): c=WHITE
            if dots(x,y,[(0,-.15,.093,.119)]): c='4c183c'
            if dots(x,y,[(0,-.21,.052,.033)]): c='ff7b95'
        else:
            y += .056
            c=mix('cf67fc','7522d3',step((hypot(x,y)-.29)*1.32))
            if dots(u,y,[(.31,.045,.219,.228)]): c='7815a5'
            if dots(u,y,[(.31,.035,.19,.189)]): c='330d4a'
            if dots(u,y,[(.31,.038,.088,.105)]): c=LIME
            if dots(u,y,[(.29,.072,.031,.038)]): c=WHITE
            if -.295<y<-.13 and u<(-.13-y)*.65: c='5c127b'
            if -.595<y<-.35 and u<.368: c='581070'
            if -.546<y<-.372 and u<.317 and abs(u-.16)>.025 and u>.021: c='e896ff'
            if .42<y<.68 and abs(x)+abs(y-.55)<.125: c='ffacf1'
            if star(x+.47,y-.42,.14): c=WHITE
        return c
    return silhouette(name,outline,76 if ghost else 70,paint,palette,lambda k,j:k,.66 if ghost else .37)

def gumball(eye):
    mesh=Sweet()
    rng=Random(6)
    candy=[PINK,WHITE,'ffcd27','58239f','1d5ecc','95ff76']
    sprinkles=[(rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(.016,.07),rng.choice(candy))
               for _ in range(95)]
    def paint(x,y):
        r=hypot(x,y)
        a=atan2(y,x)
        if eye:
            c=mix('fff8df','ff8cad',step((r-.73)*3))
            if .66<r<.85 and abs(sin(5*a+1.1*sin(20*r)))<.082 and sin(9*a)>.1: c='ee4b6b'
            if r<.64: c='143044'
            if r<.568:
                c=mix('04b298','caff40',step(.47+.32*cos(a*23)-.78*y))
                if .419<r<.472: c=mix(c,MINT,.57)
            if r<.32: c='241130'
            if r<.228: c='120c27'
            if dots(x,y,[(-.18,.216,.109,.112),(-.016,.34,.046,.046),(.17,-.206,.041,.042)]): c=WHITE
            return c
        c=mix('59f4ff','148cfa',step((r-.46)*1.65+.09*sin(y*18+x*4)))
        for u,v,size,col in sprinkles:
            if r<.84 and abs(x-u)+.84*abs(y-v)<size*1.32:
                c=col
        if star(x-.37,y+.32,.21): c=WHITE
        return jelly(x,y,c,'423bb3',r*.70)
    mesh.wheel(14,[(0,15),(15,33),(36,39),(53,35),(66,26),(72,13)],flat(39,39))
    return mesh.bake('eyeball_gum' if eye else 'jawbreaker',paint,[INK],.3)


def apple():
    mesh=Sweet()
    profile=[(0,24),(7,35),(26,44),(50,46),(65,40),(73,27),(75,14),(71,5)]
    levels=[2*z/75-1 for z,r in profile]
    mesh.wheel(14,profile,0,side=lambda k,j: band(k,j,14,levels),bottom=1)
    mesh.rod((0,0,69),(3,1,111.6),4.3,2,6)
    mesh.rod((.6,.2,76),(1,.37,82),5,3,5)
    rng=Random(724)
    sugars=[(rng.uniform(-1,1),rng.uniform(-.85,.03),rng.uniform(-1,1),
             rng.choice([CREAM,PINK,'ffdc37',ICE,'6b1c25','32f3ae'])) for _ in range(172)]
    def paint(x,y):
        lip=.38+.053*cos(x*tau*4)+.28*(.5+.5*sin(x*22))**6
        c=mix('f72034','a70b32',step(.15+.56*sin(14*x)+.26*cos(8*y)))
        if y<lip:
            c=mix('f8902e','9b3017',step(.17-.43*y+.16*sin(18*x+y)))
            if lip-y<.064: c='ffcf63'
            if lip-y<.021: c='8d2817'
            if abs(sin(9*x+.5*y))<.16 and .09<y<lip-.08: c='ffdd8c'
            for u,v,s,col in sugars:
                if abs(x-u)<.016 and abs(y-v+s*(x-u)*3)<.04: c=col
        return c
    return mesh.bake('caramel_apple',paint,['b31f21','973b1d','ffe5ac','d64525'],.31)


def roll(berry):
    mesh=Sweet()
    r,h=(37,20) if berry else (53,22)
    levels=[-1,-.86,.86,1]
    rows=[[(x*r,s*h*cos(a)*(1.31 if berry else 1),s*h*sin(a)+h) for a in angles(10)]
          for x,s in zip(levels,[.61,1,1,.61])]
    mesh.loft(rows,2,side=lambda k,j:[(levels[i],2*t/10-1) for i,t in [(k,j),(k,j+1),(k+1,j+1),(k+1,j)]])
    twisted_ends(mesh,r-1,66 if berry else 83,24,13,h)
    if berry:
        palette=['b72155','ff739d','ffdfd3','ed2849']
    else:
        palette=['4d258a','cef4ff','995beb','ff86d6']
    def paint(x,y):
        if berry:
            c=['ff4f72','ff9cbe','fff0c9','eb1e51'][int(((3*x+4*y)%1)*4)]
            t=(-y+.114)%1-.5
            if abs(x)<.47: c='ad1240' if abs(x)>.425 else 'fa2757'
            if abs(x)<.365 and abs(t)<.20:
                if (x*x*7+t*t*31-0.58)**3 - x*x*7*(t*5.56)**3 < 0: c=CREAM
            if abs(x)>.83: c='d9225b'
        else:
            t=(x+1)*5
            c=['fc6eab','ffaf59','fff475','66edbe','8dc5ff','e699f8','ff8ba2','ffd96e','6bf4e2','c888fd'][int(t)%10]
            if t%1<.125: c=mix(c,'762690',.44)
            elif t%1<.23: c=mix(c,WHITE,.55)
            if .738<abs(x)<.78: c='6740bf'
            if star(x-.22,((2*y)%1-.5),.117) or star(x+.38,((2*y+.1)%1-.5),.079): c=WHITE
        if -.35<y<-.28 and (not berry or abs(x)>.465): c=mix(c,WHITE,.56)
        return c
    return mesh.bake('taffy_squish' if berry else 'fizz_rocket',paint,palette,.34)


def belt():
    mesh=Sweet()
    rows=[]
    for i in range(10):
        t=i/9
        z=12+7.5*sin(3*pi*t-.72)
        rows.append([((t-.5)*157, y+3*cos(t*tau),z+v) for y,v in [(-31,-4),(31,-4),(31,4),(-31,4)]])
    mesh.loft(rows,flat(79,34),side=lambda k,j:flat(79,34) if j%2==0 else (0 if j==1 else 1),smooth=False)
    def paint(x,y):
        t=(y*34-3*cos((x*.5+.5)*tau)+31)*6/62
        c=['9623d5','308df9','32df95','ffdf23','ff7317','f6144f'][max(0,min(5,floor(t)))]
        if t%1<.09: c=mix(c,INK,.21)
        i,j=floor(x*64),floor(y*56)
        v=(i*345+j*89+i*j*3)%163
        if v<14: c=mix(c,WHITE,.68)
        if v>151: c=mix(c,INK,.18)
        return c
    return mesh.bake('sour_belt',paint,[RED,GRAPE],.72)


def ropes(worm):
    mesh=Sweet()
    n=8 if worm else 9
    steps=15 if worm else 10
    rows=[]
    for k in range(steps+1):
        x=k/steps
        t=tau*(x-.5)
        row=[]
        for j,a in enumerate(angles(n)):
            if worm:
                r=[6,14,16,14,13,14,14,14,14,14,15,16,18,18,15,8][k]
                y=22*sin(t)
                b=atan2(22*tau*cos(t),134)
                row.append(((x-.5)*134-sin(b)*r*cos(a),y+cos(b)*r*cos(a),18+r*sin(a)))
            else:
                r=18 if j%3==0 else 13
                u=a+t*.94
                row.append(((x-.5)*151,r*cos(u),18+r*sin(u)))
        rows.append(row)
    mesh.loft(rows,0,side=lambda k,j:[(2*i/steps-1,2*t/n-1) for i,t in [(k,j),(k,j+1),(k+1,j+1),(k+1,j)]],top=1)
    def paint(x,y):
        if worm:
            y = -y
            z=(x+1)*5.7
            c=mix('92f131','ff367d',step((x+.2)*2.6,10))
            edge='06a150' if x<-.17 else ('ffe02f' if x<.075 else 'cc1554')
            if x<.51:
                c=mix(c,edge,step(.48+.36*cos(z*tau)+.25*cos(pi*(y-.5))))
                if .26<z%1<.36 and .28<y<.71: c=mix(c,WHITE,.5)
            else:
                c=mix(c,'a70a51',step(abs(y-.5)*.67))
                if dots(x,y,[(.728,.342,.059,.091),(.728,.658,.059,.091)]): c=INK
                if dots(x,y,[(.706,.327,.021,.035),(.706,.643,.021,.035)]): c=WHITE
                if abs(y-.5)<.105 and abs(x-.864+4*(y-.5)**2)<.028: c=INK
            return c
        v=2*(y+1)
        c=mix('ff3144','790523',step((.5-.5*cos(v*tau))**.6))
        if .074<v%1<.139: c='ff8671'
        return c
    return mesh.bake('gummy_worm' if worm else 'licorice_twist',paint,
                     [LIME,PINK] if worm else ['ae0b24','b60c23'],.37)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pieces=[
        bars('snockers','SNOCKERS','793629','391525','ec8426','ffe98e','fb9941',79,35,16),
        cup(),ropes(True),disc('lollipop'),corn(),gumball(False),roll(False),belt(),gumball(True),
        character(True),bars('astro_crunch','ASTRO','275de7','301376','9d9afe','f4fbff','69eafa',78,35,16),
        roll(True),apple(),ropes(False),disc('mint_disc'),disc('gold_coin'),character(False),disc('butter_drop'),
        bars('golden_king','KING','ffd12c','de6410','c96116','fffaab','fffabc',116,51,22)]
    for i,piece in enumerate(pieces):
        piece.location = ((i%5-2)*.236,(1.5-i//5)*.175,0)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/candies_pack.blend'),compress=True)


if __name__ == '__main__':
    build()
