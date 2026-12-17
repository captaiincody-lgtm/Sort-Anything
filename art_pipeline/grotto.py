"""Pearl Grotto. Blender 3.6 --background --factory-startup -P art_pipeline/grotto.py
Local X right, Y up, Z forward. One vertex-coloured surface per reef piece.
"""
from math import pi, tau, sin, cos, sqrt
from pathlib import Path
from random import Random
import sys
import bpy
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).parent))
from hearth import Kit, ROOT, tint

OUT = ROOT/'assets/models/aquarium'
rng=Random(907)
pick=rng.choice
r=rng.uniform
night='141731'
blue='28255a'
ink='281937'
rust='8c3439'
wood='913f35'
oak='ca7040'
gold='ffc157'
brass='cd7538'
lemon='fff49a'
ice='adfff1'
teal='15ad9f'
jade='307f68'
rose='fe5466'
shell='ffe1c1'
plum='7d3386'
pink='ff85b2'
aqua='39f7ec'
stone=['373660','464577','314270','2b4165','57436c']
crown=['1c827d','206d78','368a85','2c7069']


def blend(c,d,k):
    return ''.join('%02x'%int(u+(v-u)*max(0,min(1,k))) for u,v in zip(bytes.fromhex(c),bytes.fromhex(d)))


class Reef(Kit):
    def export(self,name):
        me=bpy.data.meshes.new(name)
        me.from_pydata(self.verts,[],self.faces)
        me.update()
        assert not me.validate(),name
        paint=me.color_attributes.new(name='Reef',type='BYTE_COLOR',domain='CORNER')
        colors={}
        for f,c in zip(me.polygons,self.colors):
            if c not in colors:
                colors[c]=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1.,)
            for j in f.loop_indices:paint.data[j].color=colors[c]
        ob=bpy.data.objects.new(name,me)
        bpy.context.collection.objects.link(ob)
        mat=bpy.data.materials.new(name)
        mat.use_nodes=True
        tree=mat.node_tree
        src=tree.nodes.new('ShaderNodeVertexColor')
        src.layer_name='Reef'
        tree.links.new(src.outputs['Color'],tree.nodes.get('Principled BSDF').inputs['Base Color'])
        me.materials.append(mat)
        bpy.ops.object.select_all(action='DESELECT')
        ob.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(OUT/('decor_'+name+'.glb')),export_format='GLB',
                                  use_selection=True,export_colors=True,export_yup=True)
        n=len(bpy.context.scene.objects)-1
        ob.location=(5*(n%5),6*(n//5),0)
        print(name,len(me.polygons))

    def bead(self,p,radius,color,n=7):
        self.soft(*p,2*radius,2*radius,2*radius,color,1,n,4)

    def stitch(self,l,h,c):
        for j in range(len(l)):
            self.face([l[j-1],h[j-1],h[j],l[j]],c if isinstance(c,str) else c[j])

    def branch(self,points,radii,colors,n=7):
        pts=list(map(Vector,points))
        last=None
        for j,(p,width) in enumerate(zip(pts,radii)):
            tangent=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
            if not j:
                v=tangent.orthogonal().normalized()
            w=v.cross(tangent).normalized()
            v=tangent.cross(w)
            row=[p+width*(v*cos(tau*k/n)+w*sin(tau*k/n)) for k in range(n)]
            if j:self.stitch(last,row,colors if isinstance(colors,str) else colors[j-1])
            else:self.face(row,colors if isinstance(colors,str) else colors[0])
            last=row
        self.face(row[::-1],colors if isinstance(colors,str) else colors[-1])

    def stone(self,x,y,z,w,h,d,c=None,moss=False):
        c=c or pick(stone)
        n=rng.randint(8,11)
        points=[(tau*(j+r(-.2,.2))/n,r(.88,1.09)) for j in range(n)]
        dx,dz=r(-.17,.17),r(-.17,.17)
        for k,(t,s,col) in enumerate([(-.085,.86,night),(.25,1,tint(c,.62)),(.74,.96,c),(.92,.84,tint(c,1.15)),(1,.65,pick(crown) if moss else tint(c,1.3))]):
            row=[(x+w*(s*b*cos(a)+dx*t),y+h*(t+r(-.038,.038)),z+d*(s*b*sin(a)+dz*t)) for a,b in points]
            if k:self.stitch(prev,row,[tint(col,r(.84,1.13)) for _ in row])
            prev=row
        self.face(row[::-1],col)

    def plate(self,x,y,z,w,c,edge):
        n=28
        for k,(size,level,color) in enumerate([(.11,-.37,ink),(.82,-.13,tint(c,.53)),(1,.088,c),
                (.974,.143,edge),(.88,.099,tint(c,1.16)),(.52,.002,c),(.04,-.104,tint(c,.69))]):
            def pt(a):
                q=w*size*(1+.067*cos(7*a)+.14*sin(a*3))
                return (x+q*cos(a),y+w*level+q*(.17*cos(4*a)+.14*cos(a)),z+q*sin(a))
            row=[pt(tau*j/n) for j in range(n)]
            if k:self.stitch(prev,row,[tint(color,.846 if j%2 else 1.) for j in range(n)])
            prev=row
        self.face(row[::-1],c)

    def sponge(self,x,y,z,h,col):
        dx,dz=r(-.23,.23)*h,r(-.18,.18)*h
        n=10
        for k,(t,w,c) in enumerate([(0,.134,ink),(.6,.144,tint(col,.61)),(.91,.2,col),
              (1,.22,blend(col,pink,.56)),(1.02,.176,shell),(.96,.142,col),(.72,.115,blue)]):
            row=[(x+t*t*dx+h*w*cos(a),y+t*h+.03*h*sin(3*a),z+t*t*dz+h*w*sin(a)) for a in [j*tau/n for j in range(n)]]
            if k:self.stitch(prev,row,c)
            prev=row
        self.face(row[::-1],night)

    def fan(self,x,y,z,h,col,tip,tiers=3):
        def split(p,a,l,w,j):
            top=(p[0]+sin(a)*l,p[1]+cos(a)*l,p[2]+l*r(-.51,.51))
            mid=(p[0]+sin(a-.19)*l*.48,p[1]+cos(a)*l*.48,(p[2]+top[2])*.5)
            self.branch([p,mid,top],[w,w*.84,w*(.52 if j else .87)],
                        [blend(col,tip,.13*(tiers-j)),tip if j==0 else blend(col,tip,.16*(tiers-j))],5)
            if j==1:
                for k in (1,2,3):
                    self.bead((mid[0]+w*1.05*cos(k*2.1),mid[1]+k*w*1.47,mid[2]+.64*w),w*.471,tip,4)
            if j:
                split(top,a*.65+r(-.21,.21),l*r(.65,.91),w*.71,j-1)
                split(mid,a*.5+pick([-1,1])*r(.69,1.19),l*.85,w*.64,j-1)
            else:self.bead(top,w*.99,tip,5)
        for a in [-1.08,-.46,.08,.63,1.06]:
            split((x,y,z),a,h*r(.289,.405),h*.052,tiers)

    def blades(self,x,y,z,h,count,c,tip):
        for j in range(count):
            a=2.4*j
            length=h*r(.55,1.)
            for k in range(6):
                t=k/5
                reach=length*(t*.22+t*t*.53)
                w=(.04+.145*sin(pi*t**.75))*(1-t*.93)*length
                b=a+sin(4*t+j)*.33
                center=Vector((x+reach*cos(b),y+length*(t-.256*t*t),z+reach*sin(b)))
                vec=Vector((-sin(b)*w,0,w*cos(b)))
                row=[center+vec,center+Vector((w*.29*cos(b),w*.21,w*.29*sin(b))),center-vec]
                if k:
                    for side in range(2):
                        self.face([prev[side],row[side],row[side+1],prev[side+1]],tint(blend(c,tip,t*t),1 if side else .73))
                prev=row

    def anemone(self,x,y,z,h,c,tip):
        self.soft(x,y+h*.22,z,h*1.5,h*.62,h*1.54,tint(c,.64),.79,12,5)
        for j in range(24):
            a=j*2.4
            size=h*sqrt(j/24)
            dx,dz=size*cos(a),size*sin(a)
            pts=[(x+dx*(.42+.43*t)+h*.108*sin(5*t+j),y+h*(.18+t*(1.1-j*.017)),z+dz*(.42+.43*t)) for t in [0,.37,.7,1]]
            self.branch(pts,[h*.087,h*.074,h*.063,h*.046],[tint(c,.8),c,blend(c,tip,.52)],5)
            self.bead(pts[-1],h*.08,tip,5)


def kelp(name,c,tip,num,small=False):
    a=Reef()
    for j in range(num):
        x0,z0=(.22*cos(j*2.4),.143*sin(j*2.4)) if j else (0,0)
        h=1. if not j else r(.48,.923)
        phase=r(0,tau)
        def stalk(t):
            return Vector((x0+t*(x0+.093*sin(5*t+phase)),t*h,z0+.052*t*cos(t*6+phase)))
        steps=10 if small else 15
        pts=[stalk(k/steps) for k in range(steps+1)]
        a.branch(pts,[.014*(1-k/(steps+1)) for k in range(steps+1)],c,5)
        for k in range(1,steps+1):
            f=k/steps
            length=r(.159,.319)*(1-.43*f)
            angle=j*1.21+k*2.65
            p=stalk(f)
            if not k%3:a.bead(p,.018,'acf494',5)
            for l in range(8):
                u=l/7
                b=angle+.44*sin(4*u+k)
                width=length*(.019+.279*sin(pi*u)**.7)*(1+.17*sin(l*2.49))
                reach=length*(.67*u+.31*sin(pi*u))
                center=p+Vector((reach*cos(b),length*(u*(.33+f*.63)-.195*sin(u*pi)),reach*sin(b)))
                off=Vector((-width*sin(b),width*.34*cos(7*u),width*cos(b)))
                row=[center+off,center+Vector((0,width*.47,0)),center-off]
                if l:
                    for s in range(2):
                        color=blend(c,tip,.11+.41*f+.47*u)
                        a.face([prev[s],row[s],row[s+1],prev[s+1]],tint(color,.68 if s else 1.))
                prev=row
    a.export(name)


def gardens():
    for i,(base,tip,leaf) in enumerate([('d52458','ffac75','1da692'),('722189','ff7ddd','21869b'),('ff582e','fff172','168393')]):
        a=Reef()
        a.stone(0,0,0,.66,.25,.49,moss=True)
        a.fan(-.17,.17,-.063,1.08,base,tip)
        a.fan(.19,.144,-.158,.72,blend(base,rose,.6),shell,2)
        for j in range(6):
            a.sponge(.34+.156*cos(j*2.4),.106,.115+.13*sin(j*2.4),r(.33,.65),pick(['8437c1','7a57ce','c74698']) if i!=1 else 'f1812a')
        for j in range(3):
            a.plate(-.35+j*.034,.201+j*.109,.205,.293-j*.034,'ed5826' if i!=2 else 'cd3472','ffca71')
        a.blades(-.453,.077,-.17,.79,10,leaf,'99f1a8')
        a.blades(.063,.127,.21,.398,8,leaf,'73ecce')
        a.export(['coral_reef','lilac_reef','sun_reef'][i])
    for name,col,tip in [('orchid','d14194','ffd5a5'),('lagoon','167eae','67ffdb')]:
        a=Reef()
        a.anemone(0,0,0,.28,col,tip)
        a.blades(.21,0,-.133,.471,9,'216883',tip)
        a.blades(-.16,0,.07,.25,7,'20908c',tip)
        a.export(name)
    a=Reef()
    for j in range(7):
        a.blades(.29*cos(j*2.4),0,.17*sin(j*2.4),r(.27,.68),8,pick(['136d72','125565','1f8472']),pick(['a9e65d','66ffbf','74dbc9']))
    a.export('eelgrass')
    kelp('kelp_cluster','0b4b58','62ffb2',5)
    kelp('amber_kelp','145260','f0db46',4)
    kelp('mini_kelp','094760','39ff9b',3,True)

def castle():
    a=Reef()
    slate='535187'
    wall='8785af'
    def window(x,y,z,w,h,s):
        def lancet(width,height,bottom,col,off):
            pts=[(-1,0),(-1,.68),(-.8,.84),(0,1),(.8,.84),(1,.68),(1,0)]
            s.poly([(x+u*width*.5,bottom+v*height) for u,v in pts],z+off,col,.012)
        lancet(w*1.31,h*1.11,y-.021,'c3988a',0)
        lancet(w*1.12,h*1.04,y-.012,night,.006)
        lancet(w*.76,h*.86,y+.025,lemon if w<.3 else '142441',.012)
        s.box(x,y,z+.022,w*1.44,.035,.062,brass)
        if w<.3:s.box(x,y+h*.45,z+.019,.013,h*.84,.016,wood)
        else:
            for j in [-2,-1,0,1,2]:
                s.box(x+w*j*.144,y+h*.36,z+.023,.019,h*(.72-abs(j)*.09),.025,brass)
            s.box(x,y+h*.45,z+.033,w*.75,.025,.023,brass)
    def tower(x,z,w,h):
        a.disc(x,h*.5,z,w,h,slate,14)
        for j in range(round(h/.15)):
            for k in range(10):
                b=(k+.5*(j%2))*tau/10
                panel=Reef()
                panel.box(0,0,w*.982,w*.598,.142,.024,pick([slate,'626695','7979a3','68699c']))
                a.place(panel,x,j*.15+.075,z,b*180/pi)
        for y,rad,col in [(.105,1.19,blue),(.195,1.17,brass),(h*.56,1.09,gold),(h-.103,1.17,blue),(h-.05,1.21,brass),(h,1.28,gold)]:
            a.disc(x,y,z,w*rad,.063,col,16)
        for j in range(5):
            s=Reef()
            window(0,h-.528,w*1.038,.131,.321,s)
            a.place(s,x,0,z,j*72)
        for j in range(5):
            R=w*1.42
            y=h+.011+j*R*.457
            b=R*(1-.192*j)
            a.lathe(x,z,[(y,b,night),(y+.042,b,'14315d'),(y+R*.543,max(.01,b-R*.245),pick(['0f767e','14777b','13878b','1a636e']))],12)
        t=h+R*2.36
        a.disc(x,t+.05,z,.017,.26,brass,8)
        a.bead((x,t+.023,z),.064,gold)
        a.star(x,t+.165,z+.012,.105,lemon)
    for j in range(7):
        for k in range(7):
            a.box((k-3)*.255+(j%2)*.071,.08+j*.158,0,.248,.151,.521,pick([slate,'787595','777aab','686591']))
    for j in range(9):a.box((j-4)*.19,1.192,0,.122,.197,.535,wall)
    a.box(0,1.06,0,1.82,.076,.559,brass)
    a.box(0,.095,0,1.83,.19,.738,blue)
    window(0,.151,.346,.522,.761,a)
    for j in range(3):a.box(0,.036+j*.054,.487-j*.067,.692-j*.054,.071,.309,slate)
    tower(0,-.248,.381,2.12)
    for s in [-1,1]:
        tower(.799*s,.099,.272,1.417+.145*s)
        tower(.513*s,-.35,.201,1.814-.141*s)
        a.blades(s*.828,.004,.389,.601,9,jade,'8ae090')
        a.sponge(s*.638,.014,.49,.319,plum)
        a.fan(s*.495,.013,.426,.413,rose,pink,2)
    a.oval(0,1.187,.334,.199,.199,night,20,.083)
    for j in range(8):a.bead((.128*sin(j*pi/4),1.187+.128*cos(j*pi/4),.351),.031,aqua)
    a.star(0,1.187,.358,.109,gold)
    a.export("sunken_castle")


def bounty():
    a=Reef()
    for j in range(5):
        a.box(0,.091+.094*j,0,1.125,.091,.69,pick([wood,'84303a','a44930']))
    for s in [-1,1]:
        a.box(.56*s,.287,0,.044,.48,.709,rust)
        for z in [.355,-.355]:
            for j in [-1,1]:
                a.box(.41*j,.264,z,.093,.453,.04,brass)
                for y in [.162,.367]:a.bead((.41*j,y,z*1.065),.022,gold)
        a.box(.596*s,.29,0,.041,.218,.221,brass)
    for y in [.065,.502]:
        a.box(0,y,0,1.192,.075,.76,brass)
        a.box(0,y+.025,0,1.198,.024,.769,gold)
    # Curved raised lid with three brass bands.
    for j in range(12):
        def rim(k,x,b=0):
            t=pi*k/12
            return x,.52+.662*k/12+b*.49,-.314+.249*k/12-(.213+b)*sin(t)+b
        for x,w,b,col in [(0,.567,0,oak if j%2 else wood),(-.432,.049,.039,brass),(.432,.049,.039,brass),
                          (0,.067,.037,brass)]:
            a.face([rim(j,x-w,b),rim(j,x+w,b),rim(j+1,x+w,b),rim(j+1,x-w,b)],col)
        for s in [-1,1]:
            a.face([rim(j,.569*s),rim(j+1,.569*s),(.569*s,.847,-.174)],rust)
    a.box(0,1.179,-.071,1.173,.064,.062,gold)
    a.box(0,.402,.407,.245,.27,.065,gold)
    a.box(0,.406,.445,.194,.223,.023,brass)
    a.oval(0,.433,.459,.048,.048,ink,12)
    a.poly([(-.022,.42),(.023,.42),(.034,.344),(-.036,.344)],.46,ink)
    a.soft(0,.548,.04,1.085,.255,.569,brass,.72)
    for j in range(96):
        x,z=r(-.514,.514),r(-.252,.297)
        y=.553+.119*max(0,1-(x/.543)**2-(z/.337)**2)+r(-.012,.038)
        a.disc(x,y,z,.055,.016,pick([gold,lemon,'ec912a']),9)
    pearls=[]
    for j in range(33):
        t=j/32
        v=sin(pi*t)
        pearls.append((-.38+.62*t,.695-.495*v**1.35,.172+.302*min(1,v*3.41)))
    a.strand(pearls,.009,brass)
    for point in pearls:a.bead(point,.026,shell)
    a.oval(-.07,.15,.49,.064,.071,gold,8,.023)
    a.oval(-.07,.15,.494,.042,.05,'59ffff',8)
    for j in range(13):
        a.bead((-.537+.0895*j,1.18,-.033),.017,brass,6)
    for x in [-.56,.56]:
        a.box(x,.864,-.19,.061,.689,.048,brass)
        a.strand([(x,.537,.254),(x,.811,.113),(x,1.094,-.098)],.014,brass)
    for x,y,z in [(-.319,.681,.018),(.225,.673,.101),(.092,.685,-.097)]:
        a.lathe(x,z,[(y-.034,.002,night),(y+.059,.091,'126c78'),(y+.121,.048,aqua),(y+.122,.001,ice)],6)
    for j in range(44):
        x,z=r(-.87,.9),r(.394,.805)
        a.disc(x,.018+.015*(j%3),z,.054,.017,pick([brass,gold,lemon]),10)
    a.export('treasure_chest')


def helmet():
    a=Reef()
    a.lathe(0,0,[(.003,.498,ink),(.078,.514,brass),(.118,.509,gold),(.193,.391,'7a4846'),(.246,.298,oak),(.307,.322,brass)],24)
    a.soft(0,.553,0,.889,.885,.889,'c16b36',1,24,14)
    for j in range(3):
        b=Reef()
        for radius,z,d,col in [(.31,.346,.13,'783a31'),(.29,.395,.059,'ec9041'),(.255,.44,.054,gold),(.218,.475,.026,'512945'),(.198,.491,.012,'102441')]:
            b.oval(0,0,z,radius,radius,col,24,d)
        b.oval(.02,.046,.493,.165,.123,'146187')
        b.oval(.052,.083,.495,.094,.051,'44b2bc')
        for k in range(12):
            b.bead((.269*cos(k*pi/6),.269*sin(k*pi/6),.442),.021,'724034')
        for k in [-1,0,1]:
            size=sqrt(.215**2-(k*.102)**2)
            for s in [-1,1]:
                b.tube((k*.0715-size*.707,s*(k*.0715+size*.707),.503),
                       (k*.0715+size*.707,s*(k*.0715-size*.707),.503),.014,brass,7)
        a.place(b,0,.571,0,[0,90,-90][j])
    for x in [-.233,.233]:a.disc(x,.951,-.041,.083,.136,brass,12)
    a.strand([(-.211,1.,0),(-.161,1.106,0),(.161,1.106,0),(.211,1.,0)],.033,gold)
    for k in range(16):
        t=k*tau/16
        a.bead((.425*cos(t),.161,.425*sin(t)),.022,'673238',6)
    for side in [-1,1]:
        a.oval(.188*side,.787,.296,.046,.046,'458a77',9,.053)
        a.oval(.188*side,.787,.302,.032,.032,night,9)
    a.box(0,.151,.461,.206,.093,.07,gold)
    a.box(0,.151,.498,.179,.068,.01,ink)
    a.star(0,.15,.505,.029,lemon)
    a.export('diver_helmet')


def scallop():
    a=Reef()
    for upper in [False,True]:
        def pt(t,j):
            u=(j/48-.5)*2.61
            size=(.962+.055*cos(j*pi*.5))*t
            w=size*cos(u)
            depth=.42*sin(t*pi)*cos(u*.818)
            x=.935*size*sin(u)
            return (x,.255+w*1.31,-.476+.28*t-depth*.38+.02*cos(j*pi*.5)*t) if upper else (x,.246+.16*t-depth*.56,-.438+w*1.239)
        for k in range(9):
            for j in range(48):
                col=blend('754990','ffe2c1',k/9) if upper else blend('a05d9f','fff5cd',k/9)
                if k==8:col=gold
                a.face([pt(k/9,j),pt((k+1)/9,j),pt((k+1)/9,j+1),pt(k/9,j+1)],tint(col,[.69,1,1.12,.84][j%4]))
        for j in range(0,49,2):a.bead(pt(1,j),.027,shell)
    a.soft(0,.187,0,1.371,.354,1.18,'673c84',.67)
    def pearl(u,v):
        return (.369*cos(v)*sin(u),.593+.369*sin(v),.147+.369*cos(v)*cos(u))
    for j in range(20):
        for k in range(28):
            u,v=k*pi/14,(j-10)*pi/20
            color=blend('9566dd','ffb9df',j/8) if j<8 else blend('ffb9df','98fffc',(j-8)/12)
            a.face([pearl(u,v),pearl(u+pi/14,v),pearl(u+pi/14,v+pi/20),pearl(u,v+pi/20)],color)
    a.oval(-.109,.724,.486,.058,.045,'fffceb')
    a.star(.101,.706,.498,.078,lemon)
    for j in range(7):
        a.sponge(.42+.17*cos(j*2.42),.108,.18*sin(j*2.42),.21+.027*j,plum)
    a.export("nacre")


def timber():
    a=Reef()
    pts=[(-1.431,-.071,.186),(-1.367,.419,.077),(-1.233,1.01,.083),(-.897,1.415,.041),
         (-.389,1.547,.159),(.152,1.537,.008),(.654,1.438,-.05),(.955,1.141,-.009),(1.214,.613,.086),(1.365,-.041,.016)]
    radii=[.314,.277,.204,.196,.215,.196,.172,.235,.274,.287]
    a.branch(pts,radii,['46304a','64344b','79404b','90514d','6d3949','653845','774149','5d3443','64374a'],12)
    for j in range(5):
        a.branch([(x,y+.119*sin(k*1.81+j*.22+j),z+radius*(.812+.15*cos(j+k))) for k,((x,y,z),radius) in enumerate(zip(pts,radii))],
                 [.012+j*.002]*10,pick(['502642','a66451','d08754']),5)
    for s in [-1,1]:
        for j in range(5):
            a.branch([(1.22*s,.72,0),(s*(1.23+j*.064),.203,.29*cos(j)),(s*(1.05+j*.236),.013,.541*cos(j))],[.135,.11,.026],'593242')
        a.branch([(.86*s,1.31,0),(1.23*s,1.64,.037),(1.31*s,2.016,-.13),(1.551*s,2.239,-.194)],[.156,.098,.055,.012],'804246')
        a.branch([(1.23*s,1.64,.037),(1.51*s,1.732,.006),(1.831*s,1.977,-.04)],[.088,.049,.014],'703948')
        for j in range(4):a.plate(s*(1.342-.029*j),.531+j*.139,.233,.257-j*.026,'cc4454','ffbc7a')
        a.blades(.99*s,1.416,.058,.493,8,'2c7277','adffab')
    for j in range(8):
        x=r(-.792,.79)
        a.blades(x,1.61-.211*abs(x),.069,r(.168,.339),5,jade,'a1fbaa')
    a.export('driftwood_arch')

def shore():
    for name in ['reef_ledge','reef_crown']:
        a=Reef()
        a.stone(0,0,0,.97,.982,.95,moss=True)
        for j in range(13):
            u=tau*j/13
            a.stone(.711*cos(u),.007,.692*sin(u),r(.201,.303),r(.26,.86),r(.146,.277),moss=True)
        a.stone(0,.91,0,.756,.09,.741,'336b7e',True)
        for j in range(6):
            x=.65*cos(j*2.49)
            y=.284+.085*j
            z=.873*sqrt(1-x*x)
            for k in range(3):
                a.plate(x+.046*k,y+.044*k,z,.14-.026*k,'a94a65' if j%2 else '5b6e9c',pick(['f5a55e','e498cb','8bfaf0']))
        for j in [-.61,-.18,.38,.66]:
            a.blades(j,.76,.797*sqrt(1-j*j),.33,8,'165373','50d8b5')
        a.export(name)
    a=Reef()
    for j in range(15):
        x,z=.59*cos(j*2.4)*sqrt(j/15),.41*sin(j*2.4)*sqrt(j/15)
        s=r(.054,.172)
        a.stone(x,.001,z,s,s*.78,s*.761,pick(stone+['865678','9897ac']))
    a.export('shingle')
    a=Reef()
    for j in range(10):
        t=j*pi/5
        d=.211 if j%2==0 else .078
        u=(j+1)*pi/5
        e=.078 if j%2==0 else .211
        a.face([(0,.062,0),(e*cos(u),.016,e*sin(u)),(d*cos(t),.016,d*sin(t))],rose if j%2 else 'ff8157')
        if not j%2:
            for k in (1,2,3):
                a.bead((.048*k*cos(t),.066-.011*k,.048*k*sin(t)),.014-k*.002,shell,5)
    a.bead((0,.067,0),.019,lemon)
    a.export('starfish')
    a=Reef()
    for i in range(31):
        t=i*2.4
        h=r(.01,1.)
        s=sqrt(1-h*h)
        vec=Vector((s*cos(t),h,s*sin(t)))
        a.branch([(0,0,0),vec*.082,vec*r(.125,.173)],[.034,.021,.003],['271849','90549c'],5)
    a.export('urchin')
    a=Reef()
    for j in range(16):
        def pt(k,u):
            t=k/8
            b=u*pi/16-1.57
            return (.093*t*sin(b),(.048+.009*cos(u*pi))*sin(t*2.69)*cos(.69*b)+.01,.158*t*cos(b)-.061)
        for k in range(8):
            a.face([pt(k,j),pt(k+1,j),pt(k+1,j+1),pt(k,j+1)],shell if j%2 else 'f78e84')
    a.export('cockle')


if __name__=='__main__':
    gardens()
    castle()
    bounty()
    helmet()
    scallop()
    timber()
    shore()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/grotto.blend'),compress=True)
