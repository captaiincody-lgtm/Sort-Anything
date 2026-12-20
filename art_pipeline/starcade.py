"""Midnight Prize Vault. Run Blender in background with -P art_pipeline/starcade.py.
Local Y up, +Z towards the player. Bodies and illuminated inlays are batched separately.
"""
import sys
from pathlib import Path
from math import sin, cos, tau, pi
from random import Random
sys.path.insert(0, str(Path(__file__).parent))
from arcade import Arcade, tint, S, OUT
import bpy

ink, coal, navy, lilac = '160f31','0c0922','282052','8361cc'
plum, violet, tile, steel = '551d71','5a32ac','414275','989ce0'
gold, bronze, hot, rose = 'ffb937','ad4c28','ff257a','ff7fb0'
ice, pool, sun, pearl = '60f6ff','06b8f2','ffdb65','fff8cc'
rng = Random(773)

# Short custom 5 by 7 marquee alphabet. Each row is a run of enamel pixels.
glyphs = {
    'A':[14,17,17,31,17,17,17], 'B':[30,17,17,30,17,17,30], 'C':[15,16,16,16,16,16,15],
    'D':[30,17,17,17,17,17,30], 'E':[31,16,16,30,16,16,31], 'F':[31,16,16,30,16,16,16],
    'G':[15,16,16,23,17,17,15], 'H':[17,17,17,31,17,17,17], 'I':[31,4,4,4,4,4,31],
    'J':[31,2,2,2,2,18,12], 'K':[17,18,20,24,20,18,17], 'L':[16,16,16,16,16,16,31],
    'M':[17,27,21,21,17,17,17], 'N':[17,25,25,21,19,19,17], 'O':[14,17,17,17,17,17,14],
    'P':[30,17,17,30,16,16,16], 'Q':[14,17,17,17,21,18,13], 'R':[30,17,17,30,20,18,17],
    'S':[15,16,16,14,1,1,30], 'T':[31,4,4,4,4,4,4], 'U':[17,17,17,17,17,17,14],
    'V':[17,17,17,17,17,10,4], 'W':[17,17,17,21,21,27,17], 'X':[17,17,10,4,10,17,17],
    'Y':[17,17,10,4,4,4,4], 'Z':[31,1,2,4,8,16,31], '-':[0,0,0,31,0,0,0],
    '0':[14,17,19,21,25,17,14], '1':[4,12,4,4,4,4,14], '2':[14,17,1,6,8,16,31],
    '3':[30,1,1,14,1,1,30], '5':[31,16,16,30,1,1,30], '7':[31,1,2,4,8,8,8], '9':[14,17,17,15,1,1,14]
}

def word(text,x,y,z,w,h,colors,shadow=True):
    dx,dy = w/(len(text)*6-1),h/7
    for j,ch in enumerate(text):
        if ch==' ': continue
        for row,bits in enumerate(glyphs[ch]):
            a = 0
            while a<5:
                if not bits & (16>>a):
                    a+=1
                    continue
                b=a+1
                while b<5 and bits & (16>>b): b+=1
                u=x-w*.5+dx*(j*6+a)+(3-row)*dy*.14
                v=y+(3-row)*dy
                run=dx*(b-a)
                if shadow: m.box(u+run*.5,v-dy*.45,z-.018*h,run+dx*.42,dy*1.65,.07*h,'bf265d')
                with m.lit():
                    m.box(u+run*.5,v,z+.024*h,run+.18*dx,dy*1.01,.02*h,colors[min(len(colors)-1,row*len(colors)//7)])
                a=b

def plate(x,y,z,w,h,c,clip=.1,d=.025):
    u,v=w*.5,h*.5
    m.poly([(x+a,y+b) for a,b in [(-u+clip,-v),(u-clip,-v),(u,-v+clip),(u,v-clip),(u-clip,v),(-u+clip,v),(-u,v-clip),(-u,-v+clip)]],z,c,d)

def sign(text,x,y,z,w,h,c,colors):
    for i,col in enumerate([ink,c,navy,coal]):
        plate(x,y,z+i*.024,w-i*.065,h-i*.063,col,.16-i*.02,.14 if i==0 else .024)
    with m.lit():
        for s in S:
            for j in range(3):
                if j==0: m.box(x,y+s*(h*.5-.071),z+.041,w-.46,.018,.008,c)
                m.dot(x+s*(w*.5-.18),y+(j-1)*h*.205,z+.082,.025,pearl)
    word(text,x,y,z+.108,w-.75,h*.59,colors)

def star(x,y,z,r,col):
    m.wedge_star(x,y,z,r,col,.009,4,.24)

def wings(x,y,z,w,h,col):
    for s in S:
        for i in range(3):
            d=i*h*.32
            a=x+s*w*.41
            b=x+s*w*(.68-.05*i)
            v=y+h*.18-d
            m.poly([(a,v),(b,v+.38*h),(b-s*.12,v+.18*h),(a,v-.15*h)],z,navy,.08)
            with m.lit():
                m.tube((a,v-.035*h,z+.03),(b-s*.09,v+.28*h,z+.03),.022,[col,rose,sun][i],6)

def ship(name):
    global m
    # Blender 3.6 exports the active vertex color layer by default.
    for model,suffix in [(m,''),(m._glow,'_glow')]:
        if not model or not model.faces: continue
        key='orbit_'+name+suffix
        mesh=bpy.data.meshes.new(key)
        mesh.from_pydata(model.verts,[],model.faces)
        mesh.update()
        assert not mesh.validate(),key
        attr=mesh.color_attributes.new(name='Enamel',type='BYTE_COLOR',domain='CORNER')
        mesh.color_attributes.active_color=attr
        lut={c:tuple((v/255.)**2.2 for v in bytes.fromhex(c))+(1.,) for c in set(model.colors)}
        for face,c in zip(mesh.polygons,model.colors):
            for i in face.loop_indices: attr.data[i].color=lut[c]
        obj=bpy.data.objects.new(key,mesh)
        bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.export_scene.gltf(filepath=str(OUT/(key+'.glb')),use_selection=True,export_animations=False)
        bpy.data.objects.remove(obj,do_unlink=True)
        print('VAULT',key,len(model.faces))
    m=Arcade()

m=Arcade()
def planet(x,y,z,r,c):
    m.oval(x,y,z,r,r,ink,40,.04)
    for i in range(13):
        a=.998-i*.15
        b=max(-1.,a-.153+i*.0032)
        w0=r*max(0,1.-a*a)**.5
        w1=r*max(0,1.-b*b)**.5
        with m.lit():
            m.poly([(x-w0,y+r*a),(x+w0,y+r*a),(x+w1,y+r*b),(x-w1,y+r*b)],z+.011,[sun,'ff9336',hot,'b12184','73249d'][int(i/2.61)])
    for j in range(30):
        def point(k):
            a=pi*k/30
            return x+1.47*r*cos(a),y+.56*r*cos(a)-.28*r*sin(a),z+.071
        with m.lit(): m.tube(point(j),point(j+1),r*.047,c,6)
    with m.lit(): star(x-.71*r,y+.48*r,z+.082,.28*r,pearl)

def wall():
    # Long side-wall races, lit kickplates, and piers at the ends of the machines.
    for y,h,col in [(.14,.28,ink),(.86,.08,tile),(1.,.09,navy),(5.36,.23,ink),(5.55,.1,violet),(5.9,.2,navy)]:
        m.box(0,y,.044,17.96,h,.075,col)
    with m.lit():
        for y,c in [(.24,hot),(.97,pool),(5.34,hot),(5.48,rose),(5.8,pool)]:
            m.box(0,y,.091,17.96,.028,.022,c)
    for x in [-8.77,-5.92,-3.74,-1.48,1.48,6.34,8.77]:
        m.box(x,2.94,.051,.21,5.88,.085,ink)
        for s in S: m.box(x+s*.094,2.95,.103,.027,5.9,.04,tile)
        for y in [.31,2.75,5.28]:
            m.box(x,y,.104,.245,.42,.075,navy)
            for j in range(4): m.box(x,y-.12+j*.08,.147,.18,.036,.015,steel if j==3 else ink)
        with m.lit():
            for y,h in [(1.53,1.9),(4,1.88)]: m.box(x,y,.108,.034,h,.018,pool)
    ship('wall')

def ceiling():
    for s in S:
        for x in (2.87,6.82):
            m.box(s*x,5.92,2.27,.36,.14,13.32,ink)
            with m.lit():
                for d in S: m.box(s*x+d*.103,5.836,2.27,.035,.017,13.32,hot if x>4 else pool)
        m.box(s*7.76,5.79,0,.42,.4,17.95,navy)
        for i in range(36):
            m.box(s*7.76,5.55,-8.75+i*.5,.35,.08,.31,tile)
    for z in [-2.82,-.4,7.58]:
        m.box(0,5.82,z,15.8,.23,.31,ink)
        for s in S:
            m.box(0,5.8,z+s*.17,15.65,.18,.036,violet)
            with m.lit(): m.box(0,5.692,z+s*.118,15.65,.022,.022,hot if z<0 else pool)
            m.tube((s*7.78,4.86,z),(s*6.63,5.79,z),.091,navy,8)
            with m.lit(): m.tube((s*7.78,4.86,z+.077),(s*6.63,5.79,z+.077),.023,ice,6)
        for i in range(-15,16): m.box(.47*i,5.698,z,.32,.04,.135,tile)
    cx=3.4
    for i,r in enumerate([.45,.87,1.05,2.1,2.48,2.65]):
        m.ring_xz(0,5.83,cx,r,.076,ink,64,6)
        with m.lit(): m.ring_xz(0,5.759,cx,r,.028,[ice,hot,sun,pool,hot,lilac][i],64,6)
    for j in range(32):
        a=j*tau/32
        x,z=cos(a),sin(a)
        m.tube((x*1.08,5.83,cx+z*1.08),(x*2.44,5.83,cx+z*2.44),.028,tile)
        with m.lit():
            m.dot(x*2.3,5.76,cx+z*2.3,.053,sun if j%2 else ice)
            m.tube((x*1.14,5.78,cx+z*1.14),(x*(1.4+(j%4)*.18),5.78,cx+z*(1.4+(j%4)*.18)),.022,lilac)
    m.cyl(0,5.8,cx,.37,.26,navy,32)
    m.cyl(0,5.53,cx,.06,.56,steel,12)
    ship('roof')

def disco():
    r=.56
    m.ball(0,0,0,1.11,1.11,1.11,ink,36,16,1)
    for j in range(16):
        el=pi*((j+.5)/16-.5)
        n=max(5,int(36*cos(el)))
        for i in range(n):
            def pt(a,b):
                u=tau*(i+a)/n
                v=el+pi*b/16
                return r*cos(v)*cos(u),r*sin(v),r*cos(v)*sin(u)
            col=rng.choice([navy,tile,'462a89','225aaa','2c3070','853cad','c138a2','4491b0',lilac,steel])
            with m.lit(): m.face([pt(.04,-.45),pt(.94,-.45),pt(.94,.45),pt(.04,.45)],col)
    for j in range(64):
        def p(i):
            a=tau*i/64
            return .97*cos(a),.37*cos(a),.89*sin(a)
        with m.lit(): m.tube(p(j),p(j+1),.023,sun)
    with m.lit():
        for i in range(4):
            x,y,z=p(i*16)
            m.dot(x,y,z,.075,rose if i%2 else ice)
    ship('saturn')

def stage():
    # Six moving targets occupy x ±4.2, y 1..4.7. Recess the field behind the hoops.
    m.box(0,2.82,-.19,9.04,4.22,.19,navy)
    for s in S:
        x=s*4.83
        plate(x,2.53,.36,1.06,4.87,navy,.19,.67)
        plate(x,2.64,.39,.9,4.47,ink,.17,.035)
        for j,y in enumerate([1.26,2.2,3.22]):
            r=.36 if j!=1 else .29
            for k,clr in enumerate([steel,ink,tile,coal]):
                m.oval(x,y,.408+k*.009,r-k*.034,r-k*.034,clr,24,.012)
            m.oval(x,y,.454,.127,.127,navy,20,.02)
            with m.lit():
                m.ring_xy(x,y,.456,r-.075,.013,hot if s<0 else pool,32,5)
                m.ring_xy(x,y,.465,.08,.012,lilac,20,4)
        for j in range(9):
            with m.lit(): m.box(x,3.78+j*.063,.413,.31+.3*abs(sin(j*.75)),.034,.025,[pool,ice,sun,hot][j//3])
        for j in S:
            with m.lit(): m.box(x+j*.493,2.55,.369,.023,4.25,.023,hot if s<0 else ice)
        planet(x,4.87,.438,.435,sun)
        for j in range(3):
            px=s*(5.66+j*.266)
            m.box(px,2.42,-.11,.23,4.72-j*.72,.24,navy)
            with m.lit():
                m.box(px,2.42,.022,.056,4.4-j*.72,.021,[pool,lilac,hot][j])
        for i in range(2):
            with m.lit(): m.box(s*(4.16+i*.11),2.86,.01,.032,3.82,.028,[lilac,hot][i])
    for j in range(110):
        with m.lit():
            star(rng.uniform(-4.1,4.1),rng.uniform(1.06,4.62),-.072,rng.uniform(.009,.036),rng.choice([tile,plum,lilac]))
    for y in [.88,4.85]:
        m.box(0,y,-.022,8.79,.2,.18,ink)
        with m.lit(): m.box(0,y+(.096 if y<1 else -.096),.076,8.46,.018,.012,pool)
    sign('PRIZE TOSS',0,5.32,.09,6.73,1.035,hot,[pearl,sun,'ff9933'])
    wings(0,5.31,.07,6.6,.89,ice)
    m.box(0,.38,.23,8.85,.76,.96,navy)
    m.box(0,.43,.731,8.6,.52,.04,coal)
    for i in range(47):
        x=(i-23)*.18
        m.box(x,.45,.754,.091,.41,.02,tile)
        with m.lit(): m.box(x,.42,.771,.05,.15+.19*abs(cos(i*.46)),.01,hot if i%4==0 else pool)
    m.box(0,.78,.34,8.92,.1,.96,tile)
    plate(0,.57,.842,4.23,.5,ink,.11,.12)
    with m.lit():
        for y in [.13,.79]: m.box(0,y,.826,8.68,.035,.024,rose)
    ship('stage')

def line():
    for i in range(7):
        x=i-3
        m.cyl(x,.29,0,.049,.58,navy)
        for h in [.045,.29,.53]:
            m.cyl(x,h,0,.069,.079,steel)
            with m.lit(): m.cyl(x,h+.019,0,.072,.016,pool)
    for i in range(6):
        x=i-2.5
        m.box(x,.427,0,.91,.18,.093,ink)
        for j in range(7):
            with m.lit():
                a=x-.36+j*.12
                m.tube((a-.064,.381,.053),(a+.018,.48,.053),.024,rose if i%2 else ice,5)
    for j in S:
        for i,x in enumerate([3.52,3.81,3.95,4.26]):
            m.box(j*x,.024,-3.45,.115,.038,6.6,ink)
            with m.lit(): m.box(j*x,.044,-3.45,.042,.012,6.6,[pool,hot,hot,pool][i])
    ship('line')

    # Motor drum visible behind the Sort-O-Tron porthole.
    m.oval(0,0,0,.235,.235,coal,32,.006)
    for j in range(6):
        a=j*tau/6
        x,y=cos(a),sin(a)
        c=[hot,ice,gold,lilac,rose,pool][j]
        m.tube((0,0,.015),(.147*x,.147*y,.015),.026,navy,6)
        m.oval(.155*x,.155*y,.027,.048,.048,c,12,.016)
        with m.lit(): star(.155*x,.155*y,.031,.025,pearl)
    m.oval(0,0,.032,.069,.069,gold,18,.023)
    with m.lit(): m.wedge_star(0,0,.038,.055,sun,.005)
    ship('rotor')

    for side in S:
        m.box(.618*side,.475,.518,.039,.785,.037,navy)
        for j in range(8):
            with m.lit(): m.box(.618*side,.155+j*.092,.545,.025,.04,.018,hot if j<3 else ice)
    for j in range(12):
        m.box(.159+j*.037,.139,.512,.019,.117,.019,ink)
    for y in [1.015,1.483]:
        with m.lit(): m.box(0,y,.407,1.016,.014,.01,hot)
    m.ring_xy(-.22,.5,.549,.243,.025,ink,32,6)
    with m.lit(): m.ring_xy(-.22,.5,.569,.222,.009,ice,32,5)
    ship('sorter')

def portal():
    # Circular vault mouth, ring of sequential combination marks and backlit exit.
    for r,d,c in [(1.65,.124,navy),(1.49,.041,steel),(1.8,.043,tile)]:
        m.ring_xy(0,1.5,.147,r,d,c,56,6)
    with m.lit():
        m.ring_xy(0,1.5,.24,1.49,.022,ice,64,5)
        m.ring_xy(0,1.5,.215,1.805,.023,hot,64,5)
    for i in range(64):
        a=i*tau/64
        if sin(a)<-.86: continue
        x,y=cos(a),sin(a)
        with m.lit(): m.tube((x*1.57,1.5+y*1.57,.269),(x*(1.74 if i%4==0 else 1.65),1.5+y*(1.74 if i%4==0 else 1.65),.269),.014,sun if i%4==0 else pool)
    sign('PRIZE VAULT',0,4.35,.37,6.38,1.18,hot,[pearl,rose,hot])
    wings(0,4.35,.34,6.28,1.,ice)
    sign('EXIT',0,3.376,.3,1.64,.55,pool,[ice])
    for s in S:
        planet(s*5.68,3.84,.175,.84,ice)
        for k in range(2):
            x=(2.22+4.61*k)*s
            m.box(x,2.6,.094,.33,5.21,.138,navy)
            for j in S:
                with m.lit(): m.box(x+j*.092,2.64,.173,.022,5.12,.01,lilac)
        for k in range(9):
            y=.31+k*.22
            m.box(s*4.84,y,.041,5.95,.15,.049,navy if k%2 else ink)
    for y,c in [(5.24,pool),(5.43,hot),(5.77,lilac)]:
        m.box(0,y,.069,15.75,.176,.091,navy)
        with m.lit(): m.box(0,y,.124,15.7,.034,.025,c)
    ship('exit')

def hatch():
    # Back side of the open plug, the handwheel and radial locking bolts.
    for i,(r,c) in enumerate([(1.401,ink),(1.36,tile),(1.27,navy),(1.17,coal),(1.02,navy)]):
        m.oval(0,0,.03*i,r,r,c,48,.034)
    for j in range(12):
        a=tau*j/12
        x,y=cos(a),sin(a)
        m.tube((x*.45,y*.45,.173),(x*1.208,y*1.208,.173),.052,steel,8)
        m.oval(x*1.3,y*1.3,.159,.048,.048,gold,8,.065)
        with m.lit(): m.dot(x*1.3,y*1.3,.165,.022,sun)
        if j%2==0: m.tube((0,0,.297),(x*.735,y*.735,.297),.038,bronze,8)
    m.oval(0,0,.351,.32,.32,gold,32,.22)
    m.oval(0,0,.37,.26,.26,ink,32,.03)
    m.ring_xy(0,0,.312,.738,.061,gold,40,8)
    with m.lit():
        m.wedge_star(0,0,.392,.21,sun)
        m.ring_xy(0,0,.17,1.39,.017,pool,48,5)
        m.ring_xy(0,0,.171,1.219,.017,hot,48,5)
    ship('wheel')

def booth():
    # A recessed ticket office with a scalloped canopy, framed view and lit merchandise shelves.
    sign('TIX-E',0,3.532,1.712,2.766,.956,hot,[pearl,sun])
    wings(0,3.56,1.641,3.52,.86,pool)
    for s in S:
        x=1.955*s
        m.box(x,1.49,.16,.29,2.99,.44,navy)
        for n in range(11):
            m.box(x,.22+n*.249,.41,.245,.19,.088,violet if n%2 else tile)
            with m.lit(): m.box(x,.22+n*.249,.467,.14,.055,.035,sun if n%2 else hot)
        m.cyl(x,3.1,.31,.17,.25,bronze)
        with m.lit(): m.dot(x,3.33,.31,.158,ice)
    m.box(0,2.895,.69,4.14,.12,1.92,ink)
    for i in range(19):
        x=(i-9)*.217
        c=hot if i%2 else 'fba252'
        m.box(x,2.967,.74,.216,.078,1.92,c)
        m.box(x,2.894,1.689,.216,.163,.078,c)
        m.oval(x,2.818,1.729,.108,.096,c,14,.074)
        with m.lit():
            m.dot(x,2.841,1.745,.025,pearl)
            m.box(x,2.814,.71,.043,.024,1.53,sun)
    for y in [.51,1.11,1.71,2.31]:
        m.box(0,y-.056,.13,3.62,.112,.38,navy)
        with m.lit(): m.box(0,y-.04,.323,3.59,.025,.02,sun)
    for j in range(12):
        m.box(-1.65+j*.3,1.367,-.057,.295,2.73,.034,ink if j%2 else navy)
    for j in S:
        for i in range(5):
            with m.lit(): star(j*(1.14+.526*(i%2)),.86+i*.433,.008,.047,hot)
    # Rear brackets connect the nameplate to the canopy.
    for side in S:
        m.tube((side*.86,3.15,1.62),(side*.86,2.97,1.34),.055,ink)
    # Counter fascia, local Z=1.25 at center
    plate(0,.459,1.666,3.45,.774,ink,.116,.08)
    for s in S:
        for i in range(3):
            with m.lit(): m.box(s*1.287,.32+.153*i,1.684,.388+.095*(i%2),.041,.017,[hot,lilac,ice][i])
        m.wedge_star(s*.921,.476,1.699,.115,gold)
    word('TICKETS',0,.48,1.684,1.435,.261,[pearl,sun])
    ship('booth')

def crane():
    sign('CLAW ZONE',0,3.399,.37,4.42,.86,pool,[pearl,ice,pool])
    wings(0,3.399,.34,4.56,.84,hot)
    for s in S:
        x=2.33*s
        for i in range(3):
            m.box(x+s*i*.11,1.45,.121,.08,2.89,.15,navy)
            with m.lit(): m.box(x+s*i*.11,1.42,.208,.034,2.62,.014,[pool,lilac,hot][i])
    for i in range(3):
        x=(i-1)*1.45
        c=[hot,pool,lilac][i]
        m.box(x,2.57,.61,1.36,.138,1.21,navy)
        with m.lit(): m.box(x,2.602,1.22,1.34,.035,.025,c)
    ship('cranes')

def cat(x,y,z,r,c):
    # A little black cat in a bubble helmet, shared by the cabinet art and pinball.
    m.oval(x,y,z,r,r,ink,24,.03)
    m.oval(x,y,z+.005,r*.91,r*.91,violet,24)
    with m.lit(): m.ring_xy(x,y,z+.008,r*.945,r*.045,c,24,5)
    for s in S:
        m.poly([(x+s*r*.62,y),(x+s*r*.63,y+.68*r),(x+s*r*.09,y+.26*r)],z+.014,coal)
        m.poly([(x+s*r*.53,y+.25*r),(x+s*r*.54,y+.49*r),(x+s*r*.32,y+.29*r)],z+.017,rose)
    m.oval(x,y-.14*r,z+.022,.737*r,.577*r,coal,20)
    for s in S:
        with m.lit(): m.oval(x+s*r*.31,y-.063*r,z+.027,.15*r,.153*r,sun,10)
        m.oval(x+s*r*.31,y-.053*r,z+.029,.041*r,.132*r,ink,8)
        for j in range(2): m.tube((x+s*r*.52,y-.26*r,z+.034),(x+s*r*.9,y-(.18+.24*j)*r,z+.034),.023*r,pearl,5)
    with m.lit():
        star(x-.53*r,y+.72*r,z+.035,.212*r,pearl)
        m.heart(x,y-.245*r,z+.032,.101*r,hot,.005)

def cabinets():
    for i,(name,c,a) in enumerate([('STAR SHOOTER',hot,sun),('DOT MAZE',pool,hot),('HI SCORE',lilac,ice),('NEON RACER',gold,hot)]):
        # Raised marquee, twin speakers, service door and inset CRT reveal.
        plate(0,1.664,.372,.735,.46,ink,.053,.109)
        plate(0,1.674,.38,.695,.366,c,.043,.018)
        plate(0,1.674,.389,.667,.326,navy,.034,.012)
        word(name,0,1.698,.396,.599,.115,[pearl,a])
        for j in range(19):
            m.box((j-9)*.031,1.469,.38,.019,.039,.012,steel if j%2 else navy)
        for s in S:
            for y in (1.557,1.799):
                with m.lit(): m.box(s*.203,y,.398,.185,.009,.012,a)
            with m.lit(): star(s*.301,1.557,.406,.024,sun)
            m.box(s*.353,.425,.402,.029,.85,.026,ink)
            with m.lit(): m.box(s*.353,.428,.419,.009,.798,.007,c)
            for y,z,y2,z2 in [(.82,.403,1.,.224),(1.,.224,1.426,.358),(1.426,.358,1.9,.342)]:
                m.tube((s*.353,y,z),(s*.353,y2,z2),.012,ice if i==1 else c,6)
        for y in (.077,.788):
            m.box(0,y,.423,.673,.03,.021,tile)
        plate(0,.294,.425,.369,.26,steel,.019,.032)
        plate(0,.294,.433,.351,.245,ink,.017,.01)
        for s in S:
            m.box(s*.08,.312,.441,.099,.121,.019,navy)
            with m.lit(): m.box(s*.08,.332,.456,.069,.045,.012,hot)
            m.box(s*.08,.332,.464,.04,.009,.005,ink)
            m.box(s*.08,.281,.454,.051,.022,.009,steel)
            for k in range(4): m.box(s*.26,.224+k*.042,.408,.069,.017,.015,tile)
            for j in range(3):
                with m.lit(): m.tube((s*.13,.547+j*.053,.41),(s*.283,.591+j*.053,.41),.011,[a,c,pearl][j])
        cat(0,.61,.414,.146,a)
        # Side graphics live a few millimetres outside the old plain plywood.
        for s in S:
            x=s*.367
            for j in range(3):
                m.tube((x,1.02+j*.067,-.36),(x,1.42+j*.067,.24),.023,[ink,a,ink][j])
            for j in range(15):
                y=rng.uniform(.11,1.79)
                z=rng.uniform(-.38,.2)
                m.tube((x,y,z),(x+s*.005,y,z),.022,pearl if j%2 else ink,4)
            for j in range(4):
                m.tube((x+s*.007,1.37,-.061),(x+s*(.009+j*.005),1.37,-.061),.269-.042*j,[ink,a,navy,c][j],28)
        ship('cab'+str(i))

def prize_trim():
    # Fit all three claw cabinets without touching the grab volume.
    plate(0,2.322,.385,1.115,.428,ink,.047,.034)
    for s in S:
        m.box(s*.519,1.499,.516,.062,.998,.036,navy)
        m.box(s*.493,.461,.519,.041,.763,.044,navy)
        with m.lit():
            m.box(s*.518,1.5,.539,.017,.937,.016,ice)
            m.box(s*.499,2.33,.393,.014,.273,.013,rose)
            star(s*.45,2.365,.398,.042,sun)
        for j in range(3):
            m.box(s*.508,.16+j*.1,.551,.044,.034,.019,gold)
    # Illustrated prize hatch, ticket slots and under-lit joystick base.
    plate(-.269,.444,.535,.384,.373,navy,.034,.027)
    plate(-.269,.463,.542,.334,.228,coal,.023,.011)
    m.box(-.269,.55,.55,.301,.029,.02,steel)
    word('PRIZE',-.269,.321,.547,.21,.045,[ice],False)
    plate(.255,.549,.541,.357,.222,ink,.025,.036)
    for s in S:
        x=.255+s*.083
        m.box(x,.563,.555,.123,.146,.031,tile)
        m.box(x,.58,.575,.027,.061,.012,coal)
        with m.lit(): m.box(x,.519,.578,.081,.016,.01,hot)
    for j in range(10): m.box(.086+j*.035,.223,.507,.016,.132,.018,ink)
    with m.lit():
        m.box(0,.079,.548,.91,.019,.009,rose)
        for y,z in [(1.979,.526),(.877,.798)]: m.box(0,y,z,.955,.017,.01,pool)
        for x,r in [(-.2,.062),(.18,.073)]: m.ring_xz(x,.969,.64,r,.006,rose if x<0 else sun)
    ship('claw')

    for i in range(5):
        y=.16+i*.48
        m.box(0,y-.012,.308,1.797,.084,.063,ink)
        for s in S:
            m.box(s*.73,y-.012,.347,.311,.035,.02,tile)
            with m.lit(): m.box(s*.725,y-.012,.366,.248,.012,.01,lilac)
    for s in S:
        m.box(s*.935,1.379,.313,.087,2.723,.073,navy)
        for j in range(7):
            m.box(s*.934,.23+j*.376,.357,.047,.307,.021,tile)
        with m.lit():
            star(s*.782,2.838,.365,.073,sun)
            m.box(s*.932,1.378,.38,.013,2.59,.009,ice)
    for y in (2.95,3.052):
        m.cyl(0,y,-.05,.172,.049,navy,16)
        with m.lit(): m.cyl(0,y+.019,-.05,.173,.013,ice,16)
    ship('case')

def pin():
    plate(0,1.323,-.569,.667,.62,ink,.032,.032)
    for s in S:
        with m.lit():
            m.box(.313*s,1.313,-.555,.012,.56,.014,hot)
            m.box(.331*s,.881,.709,.012,.09,.012,pool)
    cat(0,1.32,-.555,.153,ice)
    word('MOON CAT',0,1.546,-.551,.519,.091,[pearl,sun])
    word('031790',0,1.111,-.55,.232,.051,[rose],False)
    for j in range(18):
        with m.lit(): star(rng.choice(S)*rng.uniform(.171,.28),rng.uniform(1.155,1.47),-.55,rng.uniform(.008,.025),rng.choice([lilac,sun,rose,ice]))
    def p(x,z,d=.018): return (x,.96-z*.0857+d,z)
    for s in S:
        for x in [.286,.342]:
            m.tube(p(s*x,-.564,.04),p(s*x,.662,.04),.013,steel)
        for j in range(5):
            z=-.421+j*.172
            x=s*(.119+.067*cos(j*2.))
            m.tube(p(x,z),p(x,z,.058),.046,navy,14)
            with m.lit(): m.tube(p(x,z,.054),p(x,z,.067),.036,[hot,pool,sun][j%3],14)
            m.tube(p(s*.276,z),p(s*.276,z+.121),.009,hot if s>0 else ice)
        with m.lit():
            m.tube(p(.251*s,.221),p(.146*s,.403),.013,rose)
            m.tube(p(.16*s,.493,.048),p(.037*s,.565,.048),.014,sun)
            m.tube(p(.31*s,-.563,.04),p(.31*s,.654,.04),.009,pool)
    m.dot(*p(.036,.261,.045),.024,pearl)
    ship('pin')

def bot():
    # Head ornaments parent to TIX-E's existing tracking joint.
    for s in S:
        m.tube((s*.197,.195,0),(s*.262,.195,0),.085,navy,16)
        m.tube((s*.258,.195,0),(s*.27,.195,0),.06,hot,16)
        with m.lit(): m.tube((s*.269,.195,0),(s*.279,.195,0),.044,ice,16)
    m.cyl(0,.337,0,.156,.018,navy,24)
    m.cyl(0,.368,0,.147,.06,'b51745',24)
    m.cyl(0,.398,0,.151,.013,gold,24)
    m.ball(0,.344,.139,.292,.025,.144,hot,12,4)
    with m.lit(): m.wedge_star(0,.371,.151,.03,sun,.007)
    ship('cap')

def payout():
    plate(0,.425,.168,.33,.804,navy,.026,.022)
    m.box(0,.625,.177,.246,.07,.02,coal)
    for s in S:
        m.box(.153*s,.715,.165,.027,.561,.034,tile)
        with m.lit(): m.box(s*.156,.717,.191,.011,.534,.009,rose)
    plate(0,1.075,.194,.41,.179,ink,.035,.015)
    word('PAYOUT',0,1.076,.211,.329,.072,[sun],False)
    for i in range(3):
        y=.791-i*.044
        for s in S:
            with m.lit(): m.tube((s*.065,y,.188),(0,y-.027,.188),.009,[pool,ice,sun][i],5)
    for i in range(5):
        m.box(0,.131+.047*i,.19,.207,.016,.014,tile)
    ship('pay')


def relief():
    """A stepped bas-relief of the waterfront, with inset brass and lit portholes."""
    dice = Random(278)
    piers = [-8.77,-5.92,-3.74,-1.48,1.48,6.34,8.77]
    for left,right in zip(piers,piers[1:]):
        span = right-left-.32
        mid = .5*(left+right)
        count = round(span/.52)
        unit = span/count
        for i in range(count):
            x = left+.16+(i+.5)*unit
            roof = dice.uniform(1.47,2.39)
            z = dice.uniform(.07,.148)
            w = unit-.012
            h = roof-1.045
            col = dice.choice(['292453','181339','211541'])
            light = dice.choice(['8643cf','a33d85','2264ad','28738a'])
            m.box(x,1.045+h/2,z/2,w,h,z,col)
            m.box(x+w*.41,1.045+h/2,z+.009,w*.175,h,.022,coal)
            m.box(x,roof,z/2,w+.008,.05,z+.044,navy)
            m.box(x-.02,roof+.071,z*.46,w*.65,.11,z*.93,ink)
            if i%3 != 0:
                m.box(x,roof+.148,z*.43,w*.41,.065,z*.84,tile)
                m.tube((x,roof+.16,z*.5),(x,roof+.47,z*.5),.014,steel,5)
                with m.lit(): m.box(x,roof+.46,z*.5,.036,.036,.042,rose)
            for row in range(int((h-.12)/.12)):
                y = roof-.103-row*.12
                if i%3 == 1:
                    m.box(x-w*.08,y,z+.01,w*.67,.06,.026,coal)
                    with m.lit(): m.box(x-w*.1,y,z+.025,w*.55,.017,.011,light)
                else:
                    for k in range(4):
                        xp = x+(.18*k-.36)*w
                        m.box(xp,y,z+.005,w*.11,.075,.016,coal)
                        if dice.random()<.43:
                            with m.lit(): m.box(xp,y,z+.015,w*.085,.053,.009,light)
            with m.lit(): m.box(x,roof+.007,z+.025,w-.015,.014,.013,light)
            # Recessed kick panels under each building.
            plate(x,.55,.086,w,.52,navy,.063,.06)
            plate(x,.55,.098,w-.055,.46,ink,.056,.02)
            for j in range(3):
                xx = x-.13+.091*j
                m.tube((xx,.42,.126),(xx+.10,.68,.126),.018,tile,5)
        m.box(mid,1.012,.122,span,.048,.145,bronze)
        m.box(mid,1.045,.122,span,.018,.151,gold)
        # Chamfered window arches held out from the panels.
        for side in S:
            outer = mid+side*span*.5
            inner = outer-side*.44
            for d,r,c in [(.14,.076,ink),(.194,.038,tile),(.223,.014,bronze)]:
                m.tube((outer,4.78,d),(inner,5.29,d),r,c,6)
            with m.lit():
                m.tube((outer,4.80,.245),(inner,5.31,.245),.011,rose,6)
        m.box(mid,5.274,.144,span,.066,.114,navy)
        for j in range(3):
            star(mid+.138*(j-1),5.17,.187,.055 if j!=1 else .09,gold)
    ship('relief')


wall()
ceiling()
relief()
disco()
stage()
line()
portal()
hatch()
booth()
crane()

cabinets()
prize_trim()
pin()
bot()

payout()
