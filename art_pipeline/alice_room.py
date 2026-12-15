"""Build static bedroom scenery. Local +Z faces the room, Y is up in Godot.
Run blender --background --factory-startup -P art_pipeline/alice_room.py.
Movable props, mirror layers and lighting remain under the controller.
"""
from pathlib import Path
from math import pi,tau,sin,cos,hypot
from random import Random
import bpy,runpy
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/models/alice_room'
OUT.mkdir(exist_ok=True)
runpy.run_path(str(Path(__file__).with_name('alice_fabrics.py')))
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=Random(532)
INK='180f22'
BLACK='100e19'
OAK='442039'
WINE='712043'
BERRY='a02149'
PLUM='33172e'
ROSE='be3861'
PINK='ec7694'
BLUSH='ffb396'
BONE='ffdeb3'
GOLD='d79051'
BRASS='915038'
BLUE='5963aa'
MINT='509685'
LEAF='265653'
LILAC='ae87cc'
PAPER='eec597'
SPINES=[ROSE,OAK,'a44852',BLUE,LEAF,'e1a875','72375b']


def tint(c,k):
    return ''.join('%02x'%min(255,int(v*k)) for v in bytes.fromhex(c))


class Model:
    def __init__(self):
        self.verts=[]
        self.faces=[]
        self.colors=[]

    def face(self,points,c):
        start=len(self.verts)
        self.verts.extend((x,-z,y) for x,y,z in points)
        self.faces.append(tuple(range(start,len(self.verts))))
        self.colors.append(c)

    def box(self,x,y,z,w,h,d,c):
        l,r=x-w/2,x+w/2
        b,t=y-h/2,y+h/2
        n,f=z+d/2,z-d/2
        verts=[(l,b,n),(r,b,n),(r,t,n),(l,t,n),(l,b,f),(r,b,f),(r,t,f),(l,t,f)]
        for ids,k in [((0,1,2,3),1),((7,6,5,4),.75),((3,2,6,7),1.18),((4,5,1,0),.56),((1,5,6,2),.8),((4,0,3,7),.8)]:
            self.face([verts[i] for i in ids],tint(c,k))

    def poly(self,pts,z,c,depth=0):
        p=list(pts)
        if sum(x*v-u*y for (x,y),(u,v) in zip(p,p[1:]+p[:1]))<0:p.reverse()
        self.face([(x,y,z) for x,y in p],c)
        if depth:
            for (x,y),(u,v) in zip(p,p[1:]+p[:1]):
                self.face([(x,y,z),(x,y,z-depth),(u,v,z-depth),(u,v,z)],tint(c,.64))

    def oval(self,x,y,z,r,h,c,n=16,depth=0):
        self.poly([(x+r*cos(t*tau/n),y+h*sin(t*tau/n)) for t in range(n)],z,c,depth)

    def tube(self,p,q,r,c,n=6):
        a,b=Vector(p),Vector(q)
        axis=(b-a).normalized()
        u=axis.orthogonal().normalized()*r
        v=axis.cross(u)
        off=[u*cos(j*tau/n)+v*sin(j*tau/n) for j in range(n)]
        for i,j in zip(off,off[1:]+off[:1]):
            self.face([a+i,a+j,b+j,b+i],c)
        self.face([b+i for i in off],c)
        self.face([a+i for i in reversed(off)],c)

    def star(self,x,y,z,r,c):
        self.poly([(x+sin(j*pi/4)*r*(.28 if j%2 else 1),y+cos(j*pi/4)*r*(.28 if j%2 else 1)) for j in range(8)],z,c)

    def strand(self,coords,r,c):
        for p,q in zip(coords,coords[1:]):
            self.tube(p,q,r,c,5)

    def frame(self,x,y,z,w,h,d,b,c):
        for s in [-1,1]:
            self.box(x,y+s*(h-b)/2,z,w,b,d,c)
            self.box(x+s*(w-b)/2,y,z,b,h-2*b,d,c)

    def publish(self,name):
        me=bpy.data.meshes.new(name)
        me.from_pydata(self.verts,[],self.faces)
        me.update()
        assert not me.validate(),name
        # Compact palette atlas. One opaque surface for an entire wall.
        colors=list(dict.fromkeys(self.colors))
        assert len(colors)<1024
        px=[]
        for c in colors+['000000']*(1024-len(colors)):
            px.extend([v/255 for v in bytes.fromhex(c)]+[1])
        img=bpy.data.images.new(name+'_colors',32,32,alpha=False)
        img.pixels[:]=px
        img.pack()
        uv=me.uv_layers.new()
        lut={c:((i%32+.5)/32,(i//32+.5)/32) for i,c in enumerate(colors)}
        for p,c in zip(me.polygons,self.colors):
            for j in p.loop_indices:
                uv.data[j].uv=lut[c]
        mat=bpy.data.materials.new(name)
        mat.use_nodes=True
        mat.use_backface_culling=name!='hinge_south'
        tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image=img
        tex.location=(-620,250)
        tex.interpolation='Closest'
        bs=mat.node_tree.nodes['Principled BSDF']
        bs.inputs['Roughness'].default_value=.79
        mat.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        me.materials.append(mat)
        obj=bpy.data.objects.new(name,me)
        bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),use_selection=True,export_animations=False)
        print(name,len(me.loop_triangles),'triangles')
        return obj


def panel(a,span,gaps):
    # Low rails stop at thresholds, the mirror and the two hidden wall clues.
    for y,h,d,c in [(4.19,.115,.108,INK),(4.1,.07,.077,OAK),(4.065,.016,.082,BRASS),(4.025,.04,.052,INK)]:
        a.box(0,y,d/2,span,h,d,c)
    for l,r in gaps:
        mid=(l+r)/2
        w=r-l
        a.box(mid,.5,.012,w,.93,.022,PLUM)
        for y,h,d,c in [(.95,.065,.067,INK),(.987,.02,.07,BRASS),(.895,.044,.04,OAK),(.17,.056,.047,OAK)]:
            a.box(mid,y,d/2,w,h,d,c)
        n=max(1,round(w/.63))
        for i in range(n):
            x=l+w/n*(i+.5)
            a.frame(x,.53,.034,w/n-.075,.60,.017,.024,OAK)
            a.frame(x,.53,.037,w/n-.133,.54,.012,.01,'6a3845')


def bookrow(a,left,right,y,z,scale=1):
    x=left
    while x<right-.048*scale:
        w=rng.uniform(.034,.075)*scale
        h=rng.uniform(.18,.31)*scale
        c=rng.choice(SPINES)
        a.box(x+w/2,y+h/2,z,w-.003,h,.16*scale,c)
        a.box(x+w/2,y+h-.012,z+.081*scale,w*.85,.009,.006,GOLD)
        a.box(x+w/2,y+.022,z+.081*scale,w*.95,.008,.006,BRASS)
        if rng.random()<.5:a.box(x+w/2,y+h*.55,z+.081*scale,w*.64,.052,.006,PAPER)
        x+=w


def ivy(a,x,y,z,length):
    p=(x,y,z)
    for j in range(length):
        u=x+sin(j*.83)*.04
        v=y-j*.066
        q=(u,v,z+.018*cos(j*.92))
        if j:a.tube(p,q,.008,LEAF,4)
        p=q
        s=(-1)**j
        l=rng.uniform(.05,.095)
        a.poly([(u,v),(u+.48*l*s,v+.01),(u+s*l,v-.025),(u+s*l,v-.093),
                (u+.25*s*l,v-.064)],q[2]+.01,rng.choice([LEAF,MINT,'397463']))
        a.poly([(u,v),(u+s*l,v-.093),(u+.25*s*l,v-.064)],q[2]+.012,'194342')


def pot(a,x,y,z):
    a.box(x,y+.065,z,.16,.13,.155,WINE)
    a.box(x,y+.137,z,.197,.031,.19,BRASS)
    a.star(x,y+.062,z+.08,.041,GOLD)
    for j in range(11):
        u,v=x+rng.uniform(-.175,.175),y+rng.uniform(.24,.43)
        d=z+rng.uniform(-.05,.05)
        a.tube((x,y+.14,z),(u,v,d),.008,LEAF)
        a.poly([(u-.04,v-.028),(u,v+.12),(u+.048,v+.018),(u,v-.06)],d+.002,rng.choice([MINT,'639f6f',LEAF]))


def drawer(a,x,y,z,w,h):
    a.box(x,y,z,w,h,.034,INK)
    a.box(x,y,z+.023,w-.035,h-.028,.025,OAK)
    a.frame(x,y,z+.039,w-.09,h-.067,.013,.012,'71343f')
    for s in [-1,1]:
        a.oval(x+s*.19*w,y,z+.07,.024,.024,GOLD,10,.034)
    a.box(x,y,z+.073,.37*w,.017,.028,BRASS)


def moon(a,x,y,z,r,c):
    shape=[(x+r*cos(i*tau/32),y+r*sin(i*tau/32)) for i in range(6,31)]
    shape+=[(x+r*(.69+.9*cos(i*tau/32)),y+r*(.28+.9*sin(i*tau/32))) for i in range(23,9,-1)]
    a.poly(shape,z,c)


def arch(a,x,y,z,w,h,c,r=.028):
    pts=[(x+w*cos(j*pi/32),y+h*sin(j*pi/32),z) for j in range(33)]
    a.strand(pts,r,c)


def window(a):
    x=-2.30
    # Recessed glass, rounded transom, lancet glazing bars and gilded sill.
    a.box(x,2.53,.042,1.96,2.42,.072,BLACK)
    for sign in [-1,1]:
        a.box(x+sign*.92,2.45,.107,.126,2.22,.14,OAK)
        a.box(x+sign*.83,2.45,.144,.023,2.18,.036,GOLD)
        a.box(x+sign*.365,2.4,.128,.043,2.04,.06,INK)
        a.box(x+sign*.35,2.4,.159,.009,2.04,.013,BRASS)
        a.poly([(x+sign*.96,3.83),(x,3.83)]+[(x+sign*.87*sin(j*pi/48),2.877+.79*cos(j*pi/48)) for j in range(25)],.109,INK)
    arch(a,x,2.88,.145,.864,.79,OAK,.061)
    arch(a,x,2.88,.186,.827,.757,GOLD,.012)
    for y in [1.45,2.30,3.37]:
        a.box(x,y,.128,1.8,.049,.056,INK)
        a.box(x,y+.019,.159,1.8,.009,.012,BRASS)
    for y,w,h,d,c in [(1.384,2.08,.085,.28,INK),(1.43,2.11,.044,.3,BRASS),(1.32,1.93,.064,.17,OAK)]:
        a.box(x,y,d*.5,w,h,d,c)
    a.tube((x-1.13,3.83,.23),(x+1.13,3.83,.23),.026,GOLD)
    for s in [-1,1]:
        a.oval(x+s*1.10,3.83,.26,.06,.06,GOLD,12,.06)
        # Gathered velvet with continuous pleats, tied back clear of the mattress.
        def point(i,j):
            t=i/24
            v=j/20
            k=abs(v-.64)
            width=.146+1.31*k**1.52
            return (x+s*(.947-.06*cos(v*pi)-width*t),3.805-v*2.62+.04*sin(t*25)*v**6,
                    .229+.053*cos(t*8*pi)+.055*sin(v*pi*2))
        for i in range(24):
            for j in range(20):
                p=[point(i,j),point(i+1,j),point(i+1,j+1),point(i,j+1)]
                a.face(p if s>0 else p[::-1],tint('ab1c4e',.72+.29*cos((i+.5)*pi/3)))
        a.strand([point(24,j) for j in range(21)],.013,'e6a365')
        a.tube((x+s*.82,2.07,.25),(x+s*1.008,2.14,.25),.028,GOLD)
        a.oval(x+s*.875,2.07,.285,.045,.045,BRASS,n=12,depth=.04)
        a.strand([(x+s*.875,2.07,.267),(x+s*.824,1.9,.262),(x+s*.824,1.82,.262)],.012,GOLD)
    for i in range(17):
        u=i/16
        a.oval(x+1.88*(u-.5),3.81,.274,.026,.053,GOLD,10)
    for k in range(3):
        w=.56
        a.strand([(x+(k-1)*w+w*(j/16-.5),3.78-.19*sin(j*pi/16),.289) for j in range(17)],.009,BRASS)
        a.star(x+(k-1)*w,3.56,.304,.065,BONE)


def vitrine(a):
    x=-.08
    a.box(x,2.033,.038,2.10,1.08,.06,INK)
    for y in [1.82,2.34]:
        a.box(x,y,.078,2,.45,.026,'59233f')
        for j in range(6):
            u=-.92+j*.34
            a.oval(u,y,.095,.145,.191,'35162c',20)
            a.star(u,y-.025,.098,.049,'82405a')
            a.oval(u,y+.13,.101,.012,.012,GOLD,8)
        a.box(x,y-.255,.368,2.13,.078,.025,INK)
        a.box(x,y-.236,.385,2.11,.012,.007,BRASS)
    for s in [-1,1]:
        a.box(x+s*1.03,2.07,.215,.07,1.17,.38,INK)
        a.box(x+s*1.03,2.07,.41,.021,1.14,.028,BRASS)
        for y in [1.54,2.05,2.57]:
            a.box(x+s*1.03,y,.236,.107,.103,.425,OAK)
            a.star(x+s*1.03,y,.451,.046,GOLD)
    a.box(x,2.625,.196,2.23,.10,.458,INK)
    a.box(x,2.678,.19,2.26,.022,.47,BRASS)
    a.poly([(x-1.06,2.69),(x-.7,2.8),(x-.34,2.91),(x,3.11),(x+.34,2.91),(x+.7,2.8),(x+1.06,2.69)],.255,INK,.17)
    a.oval(x,2.916,.276,.143,.144,'672347')
    moon(a,x-.015,2.94,.286,.094,GOLD)
    for s in [-1,1]:
        for j in range(3):a.star(x+s*(.235+.115*j),2.825-j*.034,.289,.041-.007*j,PINK)
    a.box(x,2.7,.394,1.08,.18,.066,PLUM)
    a.frame(x,2.7,.43,1.06,.17,.024,.014,GOLD)
    a.box(x,1.452,.156,1.98,.084,.28,OAK)
    for j in range(8):
        u=x-.86+j*.244
        a.tube((u,1.48,.255),(u,1.36,.31),.016,GOLD)
        if j in [1,3,6]:
            a.tube((u,1.38,.31),(u,1.18,.31),.008,BRASS)
            if j==3:a.oval(u,1.14,.312,.06,.058,ROSE)
            else:a.star(u,1.15,.315,.068,GOLD)

def photo(a,x,y,z,r,slant,c):
    def tile(points,color,offset):
        a.poly([(x+r*(u*cos(slant)-v*sin(slant)),y+r*(u*sin(slant)+v*cos(slant))) for u,v in points],z+offset,color)
    tile([(-1,-1.28),(1,-1.28),(1,1.28),(-1,1.28)],PAPER,0)
    tile([(-.86,-.71),(.86,-.71),(.86,1.1),(-.86,1.1)],c,.003)
    a.oval(x-r*.27,y+r*.55,z+.005,.21*r,.21*r,BONE)
    tile([(-.86,-.7),(-.86,-.2),(-.38,.21),(0,-.22),(.53,.4),(.86,.12),(.86,-.7)],INK,.007)
    a.oval(x-sin(slant)*r,y+r*cos(slant),z+.014,.017,.017,ROSE,8,.01)


def desk(a):
    x=2.12
    a.box(x,2.02,.077,1.72,1.045,.109,'9f5b43')
    a.frame(x,2.02,.128,1.80,1.12,.09,.056,INK)
    a.frame(x,2.02,.171,1.71,1.03,.023,.013,GOLD)
    for j in range(8):
        u=1.4+j*.206
        a.tube((u,2.4-.16*sin(pi*j/8),.16),(u+.206,2.4-.16*sin(pi*(j+1)/8),.16),.009,INK)
    for j in range(4):
        u=1.48+j*.387
        photo(a,u,2.21-.15*sin(j*.98),.17,.143,[-.12,.1,-.24,.12][j],['405484','9f3261','7e6799','435774'][j])
    for j,u in enumerate([1.56,2.21,2.57]):
        v=[1.76,1.73,1.77][j]
        a.box(u,v,.159,.29,.32,.015,PAPER)
        a.box(u,v+.092,.173,.194,.022,.012,BERRY)
        for i in range(4):a.box(u-.015,v+.036-i*.032,.174,.197-.03*(i%2),.011,.009,'ab755a')
        a.oval(u+.09,v-.084,.186,.039,.041,ROSE,10)
        a.oval(u,v+.127,.183,.02,.021,INK)
    a.box(x,2.726,.17,1.93,.078,.33,INK)
    a.box(x,2.734,.344,1.89,.017,.015,GOLD)
    bookrow(a,1.32,1.78,2.766,.213)
    bookrow(a,2.22,2.51,2.766,.226,.79)
    pot(a,2.86,2.766,.2)
    ivy(a,2.96,2.826,.355,13)
    ivy(a,2.78,2.8,.35,6)
    a.box(2.03,2.89,.21,.31,.248,.095,WINE)
    a.frame(2.03,2.89,.268,.305,.24,.03,.016,GOLD)
    a.star(2.03,2.89,.294,.078,BLUSH)
    # Deep apron and brass-capped legs. Leave the footwell clear.
    a.box(2.15,.732,1.22,1.82,.102,.044,INK)
    a.box(2.15,.748,1.244,1.82,.016,.016,BRASS)
    for u in [1.32,2.98]:
        a.box(u,.365,1.10,.098,.70,.103,OAK)
        for y in [.06,.61]:a.box(u,y,1.10,.117,.063,.113,BRASS)
    bookrow(a,2.59,2.99,.803,.39,.92)
    for i,c in enumerate([OAK,BLUE,GOLD]):
        a.box(1.43,.831+i*.058,.46,.31,.051,.216,c)


def bats(a,x,y,z,k,c):
    a.poly([(x+u*k,y+v*k) for u,v in [(-1,.34),(-.48,.28),(-.14,.09),(-.11,.24),(0,.15),(.11,.24),(.14,.09),(.48,.28),(1,.34),(.78,.08),(.72,-.14),(.49,-.06),(.33,-.24),(.2,-.16),(0,-.41),(-.2,-.16),(-.33,-.24),(-.49,-.06),(-.72,-.14),(-.78,.08)]],z,c,.014)


def display_case(a,x,z,w,h):
    for i in range(3):
        drawer(a,x,(i+.53)*h/3,z,w-.019,h/3-.014)
    a.box(x,h-.023,z+.021,w+.02,.043,.064,INK)
    a.box(x,h-.018,z+.057,w,.011,.015,BRASS)


def west(a):
    # Local x is minus world z.
    panel(a,6.6,[(-3.28,-.24),(-.23,1.04)])
    a.box(2.16,.46,.013,2.24,.86,.024,'754651')
    for y in [.067,.493,.842]:
        a.box(2.16,y,.029,2.24,.013,.006,OAK)
    for i in range(5):
        x=-2.55+.385*i
        a.oval(x,2.88,.055,.204,.204,INK,32,.031)
        for j in range(3):
            a.oval(x,2.88,.057+j*.002,.182-.031*j,.182-.031*j,['362536','27182f','180f22'][j],32)
        a.oval(x,2.88,.064,.071,.071,SPINES[i])
        a.oval(x,2.88,.068,.012,.012,GOLD)
        a.star(x-.12,2.965,.071,.027,'b188a7')
    a.box(-1.75,2.05,.062,1.136,.183,.076,INK)
    a.frame(-1.75,2.05,.108,1.123,.179,.025,.015,BRASS)
    a.box(-1.75,1.46,.311,1.98,.068,.046,INK)
    a.box(-1.75,1.48,.34,1.96,.015,.022,ROSE)
    for s in [-1,1]:
        x=-1.75+s*.882
        a.tube((x,1.20,.045),(x,1.45,.292),.027,BRASS)
    # Low cubbies full of LP spines and an amplifier grille.
    a.box(-1.75,.39,.812,1.64,.775,.039,INK)
    for i in range(3):
        x=-2.28+i*.528
        a.frame(x,.39,.857,.51,.677,.058,.037,OAK)
        if i==1:
            for j in range(18):
                a.box(x,.187+.025*j,.874,.414,.012,.02,'6d4351')
            for j in range(4):
                a.oval(x-.156+j*.105,.656,.89,.028,.028,GOLD,n=10,depth=.028)
        else:
            for j in range(16):
                u=x-.204+j*.027
                h=rng.uniform(.415,.55)
                a.box(u,.097+h/2,.861,.022,h,.053,rng.choice(SPINES))
                a.box(u,.192,.89,.022,.016,.012,BONE)
    a.box(-1.75,.745,.824,1.685,.066,.099,PLUM)
    a.box(-1.75,.758,.879,1.665,.018,.011,BRASS)
    for j in range(5):
        photo(a,.52,1.58+j*.304,.07,.109,.12*cos(j*2),SPINES[j])
    a.strand([(.52,1.32,.056),(.52,3.05,.056)],.008,BLACK)
    for x,y,s in [(-.41,3.2,.20),(.07,3.35,.17),(.59,3.45,.25),(1.07,3.29,.19),(1.53,3.5,.15)]:
        bats(a,x,y,.069,s,INK)
    ivy(a,2.55,4.04,.122,18)
    ivy(a,2.74,4.01,.098,11)
    # A spare ticket and illustrated show flyers on the console side.
    for i in range(3):
        x=-2.42+i*.21
        a.box(x,1.12,.091,.18,.21,.013,SPINES[2+i])
        a.star(x,1.14,.102,.059,BLUSH)
        a.box(x,1.052,.105,.12,.016,.01,PAPER)


def east(a):
    panel(a,6.6,[(-3.28,-.1),(1.31,3.25)])
    display_case(a,-.6,.713,1.225,.88)
    # Gothic mirror crown, leaving all of the glass clear.
    arch(a,.72,2.13,.128,.50,.31,INK,.041)
    arch(a,.72,2.13,.164,.476,.28,BRASS,.011)
    moon(a,.72,2.255,.17,.115,GOLD)
    for s in [-1,1]:
        a.star(.72+s*.224,2.199,.173,.047,PINK)
        a.box(.72+s*.526,1.13,.104,.039,2.06,.082,BRASS)
    for j in range(6):
        x=-1.75+j*.564
        bats(a,x,3.245+.15*cos(j),.082,.15+.035*(j%2),INK)
    # Fixed cornice above the double doors, keeps the arc of both doors free.
    for y,w,d,c in [(2.455,1.41,.88,INK),(2.514,1.48,.923,OAK),(2.558,1.504,.96,BRASS)]:
        a.box(2.08,y,d/2,w,.052,d,c)
    for i,c in enumerate([OAK,WINE]):
        a.box(1.81,2.701+i*.234,.421,.71-i*.11,.22,.417,c)
        a.box(1.81,2.779+i*.234,.421,.738-i*.11,.054,.451,INK)
        a.box(1.81,2.706+i*.234,.645,.13,.088,.032,GOLD)
    pot(a,2.493,2.586,.627)
    ivy(a,2.702,2.648,.933,11)
    for y in [2.77,2.99]:
        a.star(.72,y,.093,.079,BLUSH)


def south(a):
    panel(a,7,[(-3.48,-.844),(.844,3.48)])
    # Garlands sit well above the finished puzzle and light switches.
    for side in [-1,1]:
        for j in range(8):
            x=side*(.99+j*.29)
            y=3.49-.31*sin(j*pi/7)
            a.tube((x,4.06,.071),(x,y,.071),.005,BRASS,4)
            if j%3:a.star(x,y,.082,.065,BLUSH)
            else:moon(a,x,y,.081,.112,GOLD)
    for j in range(3):
        photo(a,-1.22,1.89+j*.311,.084,.12,-.076+.065*j,SPINES[j+2])
    # Brass hooks with a satchel and a striped scarf beside the bedroom door.
    a.box(-1.83,1.316,.103,1.216,.11,.163,INK)
    for x in [-2.27,-1.98,-1.69,-1.41]:
        a.tube((x,1.308,.154),(x,1.33,.251),.023,GOLD)
    for k in range(12):
        a.box(-2.27,1.287-k*.079,.174,.168,.079,.07,WINE if k%2 else INK)
    a.strand([(-1.87,.727,.163),(-1.69,1.334,.221),(-1.462,.727,.163)],.028,INK)
    a.box(-1.66,.57,.18,.508,.405,.212,PLUM)
    a.box(-1.66,.692,.307,.524,.211,.067,WINE)
    a.box(-1.66,.592,.357,.104,.101,.039,GOLD)
    a.box(-1.66,.592,.385,.06,.053,.024,INK)
    for j in range(3):
        bats(a,1.41+j*.479,3.012+.12*sin(j*3),.081,.17,INK)


def leaf(a,s):
    # Local +X runs from hinge to center, depth sign follows the hinge.
    for y,h in [(.51,.819),(1.644,1.32)]:
        for z,w,b,c in [(.052,.533,.048,INK),(.08,.492,.012,BRASS),(.085,.414,.026,OAK)]:
            a.frame(.29,y,z*s,w,h-(.533-w),.042,b,c)
    a.box(.29,1.641,.067*s,.378,1.176,.042,PLUM)
    a.oval(.29,1.695,.104*s,.154,.249,INK)
    a.oval(.29,1.695,.108*s,.132,.215,WINE)
    a.star(.29,1.695,.112*s,.102,GOLD)
    for y in [1.227,2.062,.48]:a.star(.29,y,.115*s,.063,BLUSH)
    a.box(.48,.99,.082*s,.081,.232,.081,INK)
    a.tube((.48,.932,.135*s),(.48,1.064,.135*s),.021,GOLD)


north=Model()
panel(north,7,[(-3.48,1.16),(3.14,3.48)])
# Faded backing boards under the desk and bed, behind the existing clue decals.
north.box(2.15,.42,.004,1.98,.82,.007,'815664')
for y in [.124,.532,.786]:
    north.box(2.15,y,.009,1.98,.013,.003,OAK)
window(north)
vitrine(north)
desk(north)
drawer(north,-1.12,.405,.719,.525,.237)
drawer(north,-1.12,.153,.719,.525,.237)
north.publish('window_wall').location=(0,3.3,0)
for name,draw,loc,ang in [('music_wall',west,(-3.5,0,0),pi/2),('mirror_wall',east,(3.5,0,0),-pi/2),
                           ('door_wall',south,(0,-3.3,0),pi)]:
    model=Model()
    draw(model)
    obj=model.publish(name)
    obj.location=loc
    obj.rotation_euler.z=ang
for s in [-1,1]:
    model=Model()
    leaf(model,s)
    obj=model.publish('hinge_south' if s<0 else 'hinge_north')
    obj.location=(2.76,-2.66 if s<0 else -1.5,0)
    obj.rotation_euler.z=pi/2 if s<0 else -pi/2
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/alice_room.blend'),compress=True)
