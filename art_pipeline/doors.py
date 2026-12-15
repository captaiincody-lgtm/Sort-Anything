"""Rebuild the eight hallway and house entrances with Blender 3.6+.
Run blender -b --factory-startup --python-exit-code 1 -P art_pipeline/doors.py
Coordinates are in centimetres from the threshold, facing the visitor.
"""
import bpy
from pathlib import Path
from math import sin,cos,pi,tau,hypot
from random import Random

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/models/props'
INK='20152c'
DARK='120e23'
BRASS='d48a42'
GOLD='ffcb68'
PALE='fff2bc'
WHITE='fff7ef'
ROSE='fb4486'
MINT='58edc5'
AQUA='45ddff'
BERRY='a51a49'
PURPLE='a878ff'
GREEN='439067'
TEAL='16465a'
BLUE='226abb'
PINK='ff9ab7'


def shade(color,k):
    return ''.join('%02x'%min(255,round(v*k)) for v in bytes.fromhex(color))


def circle(x,y,r,h=None,n=24):
    return [(x+r*cos(t*tau/n),y+(h or r)*sin(t*tau/n)) for t in range(n)]


def rect(x,y,w,h,b=0):
    u,v=w/2,h/2
    if not b:
        return [(x-u,y-v),(x+u,y-v),(x+u,y+v),(x-u,y+v)]
    return [(x-u+b,y-v),(x+u-b,y-v),(x+u,y-v+b),(x+u,y+v-b),
            (x+u-b,y+v),(x-u+b,y+v),(x-u,y+v-b),(x-u,y-v+b)]


class Relief:
    def __init__(self):
        self.points=[]
        self.faces=[]
        self.tones=[]
        self.z=0

    def face(self,ids,c):
        self.faces.append(tuple(ids))
        self.tones.append(c)

    def shape(self,points,c,z=None,thick=0):
        if z is None:
            self.z+=.021
            z=self.z
        p=list(points)
        if sum(a*d-b*f for (a,b),(f,d) in zip(p,p[1:]+p[:1]))<0:
            p.reverse()
        i=len(self.points)
        n=len(p)
        self.points.extend((x,-z,y) for x,y in p)
        self.face(range(i,i+n),c)
        if thick:
            self.points.extend((x,-z+thick,y) for x,y in p)
            self.face(reversed(range(i+n,i+2*n)),shade(c,.4))
            for j in range(n):
                a=i+j
                b=i+(j+1)%n
                self.face([a,a+n,b+n,b],shade(c,.55))

    def box(self,x,y,w,h,c,b=0,z=None,d=0):
        self.shape(rect(x,y,w,h,b),c,z,d)

    def oval(self,x,y,r,c,h=None,n=24,z=None,d=0):
        self.shape(circle(x,y,r,h,n),c,z,d)

    def line(self,pts,width,c):
        for (x,y),(u,v) in zip(pts,pts[1:]):
            a,b=u-x,v-y
            l=hypot(a,b)
            if l==0:
                continue
            a,b=a/l*width*.5,b/l*width*.5
            self.shape([(x-b,y+a),(u-b,v+a),(u+b,v-a),(x+b,y-a)],c)

    def star(self,x,y,r,c,points=4,ratio=.33):
        self.shape([(x+sin(t*pi/points)*r*(ratio if t%2 else 1),
                     y+cos(t*pi/points)*r*(ratio if t%2 else 1)) for t in range(points*2)],c)

    def gem(self,x,y,r,c):
        self.oval(x,y,r,INK,n=10)
        self.oval(x,y,r*.8,shade(c,.72),n=10)
        self.oval(x,y+r*.18,r*.69,c,n=10)
        self.oval(x-r*.21,y+r*.36,r*.28,PALE,n=6)

    def save(self,name):
        objmesh=bpy.data.meshes.new(name)
        objmesh.from_pydata([tuple(t*.01 for t in point) for point in self.points],[],self.faces)
        objmesh.update()
        assert not objmesh.validate(),name
        # One indexed palette and one surface, including all the inlay.
        lookup=list(dict.fromkeys(self.tones))
        assert len(lookup)<=256
        pixels=[]
        for c in lookup+['000000']*(256-len(lookup)):
            pixels.extend([v/255 for v in bytes.fromhex(c)]+[1])
        img=bpy.data.images.new(name+'_enamel',16,16,alpha=False)
        img.pixels[:]=pixels
        img.pack()
        uv=objmesh.uv_layers.new()
        for face,tone in zip(objmesh.polygons,self.tones):
            i=lookup.index(tone)
            for j in face.loop_indices:
                uv.data[j].uv=((i%16+.5)/16,(i//16+.5)/16)
        mat=bpy.data.materials.new(name+'_inlay')
        mat.use_nodes=True
        mat.use_backface_culling=True
        tree=mat.node_tree
        tex=tree.nodes.new('ShaderNodeTexImage')
        tex.image=img
        tex.interpolation='Closest'
        tex.location=(-650,240)
        bs=tree.nodes.get('Principled BSDF')
        bs.inputs['Roughness'].default_value=.74
        tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        objmesh.materials.append(mat)
        obj=bpy.data.objects.new(name,objmesh)
        bpy.context.collection.objects.link(obj)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
        bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),use_selection=True,
                                  export_format='GLB',export_animations=False)
        print(name,len(objmesh.loop_triangles),len(lookup))
        return obj


def arch(w,bottom,top,rise):
    return [(-w,bottom),(w,bottom)]+[(w*cos(t*pi/24),top-rise+rise*sin(t*pi/24)) for t in range(25)]


def shell(a,oak,base,trim,piping,rise):
    # Carved jambs, recessed stiles and the common double fillet.
    a.shape(arch(79,0,258,rise),INK,5,11)
    a.shape(arch(77,1,256,rise),oak,8,4)
    a.shape(arch(74,1,253,rise),trim,8.2)
    a.shape(arch(72.3,1,251,rise),oak,8.3)
    a.shape(arch(65,0,245,rise*.91),INK,8.4)
    a.shape(arch(61,2,240,rise*.87),base,8.6)
    a.shape(arch(57,6,235,rise*.84),shade(base,.64),8.8)
    a.shape(arch(55.5,8,233,rise*.82),base,8.9)
    a.z=9
    rng=Random(318)
    for i in range(9):
        x=(i-4)*12
        high=231-rise*.8*(1-(1-(x/56)**2)**.5)
        a.box(x-5,(high+10)/2,1.5,high-10,shade(base,.68))
        a.box(x-3.8,(high+10)/2,1,high-10,shade(base,1.22))
        for j in range(4):
            a.box(x+rng.randint(-2,4),rng.randrange(28,184),rng.choice([.6,1.2]),rng.randint(8,33),shade(base,rng.choice([.86,1.12])))
    for s in [-1,1]:
        a.box(69*s,103,9,198,shade(oak,1.24),1,10,3)
        a.box(66*s,103,1.7,196,trim,0,10.3)
        for y in [13,199]:
            a.box(70*s,y,20,23,INK,2,12,6)
            a.box(70*s,y,17,20,oak,2,12.3)
            a.box(70*s,y+7,17,2,piping,0,12.6)
            a.box(70*s,y-7,17,2,trim,0,12.6)
        a.z=12.75
        a.gem(70*s,199,5,trim)
        a.star(70*s,13,5,trim)
    a.box(0,3,129,6,INK,0,12,7)
    a.box(0,5,126,1.7,trim,0,12.2)
    # Matching lower recessed panel with its own room-specific trim.
    for w,h,z,c in [(106,65,10.35,INK),(102,61,10.5,trim),(99,58,10.7,oak),(93,52,10.9,base)]:
        a.box(0,48,w,h,c,5,z)
    a.z=11


def knob(a,c,theme):
    # A chamfered escutcheon and faceted brass knob with a dark keyhole.
    x=46
    a.box(x,104,15,37,INK,4,15,6)
    a.box(x,104,12,34,c,3,15.2)
    a.box(x,104,9,30,shade(c,.56),2,15.4)
    a.oval(x,96,2.3,INK,n=10,z=15.5)
    a.box(x,93,2.8,5,INK,z=15.6)
    a.oval(x,111,7,INK,n=12,z=16,d=1)
    a.oval(x,111,4,c,n=12,z=19,d=3.5)
    a.oval(x,111,7,shade(c,.73),n=12,z=22,d=3.2)
    a.z=22.1
    a.gem(x,111,6.9,theme)
    for y in [40,107,180]:
        a.box(-59,y,6,16,INK,1,12.6,4)
        a.box(-59,y,4,13,c,1,13)
        a.box(-59,y,4,2,PALE,0,13.2)


def bezel(a,y,r,field,c=BRASS,studs=0):
    for k,(inset,tone) in enumerate([(0,INK),(2,c),(4,shade(c,.62)),(7,c),(8,INK),(10,field)]):
        a.oval(0,y,r-inset,tone,n=40,z=12+k*.23,d=3.7 if not k else .3)
    a.z=13.2
    for i in range(studs):
        t=tau*(i+.5)/studs
        a.gem((r-5.5)*cos(t),y+(r-5.5)*sin(t),2.65,GOLD)


def heart(a,x,y,r,c):
    a.shape([(x+u*r,y+v*r) for u,v in [(-1,.27),(-.85,.65),(-.44,.84),(0,.51),(.44,.84),(.85,.65),(1,.27),(.87,-.14),(0,-1),(-.87,-.14)]],c)


def sweet(a):
    oak,base,trim='562044','982350','ff9749'
    shell(a,oak,base,trim,PALE,22)
    # Confectioner's striped canopy with scalloped cherry and cream valance.
    for side in (-1,1):
        a.box(70*side,105,10,159,'f9cda9',1,11,2)
        a.z=11.1
        for y in range(26,171,16):
            x=side*70
            a.shape([(x-5,y),(x+5,y+7),(x+5,y+15),(x-5,y+8)],'f02d55')
    a.box(0,220,158,26,INK,2,15,10)
    a.z=15.4
    for i in range(-5,6):
        x=i*14
        c='ff6241' if i%2 else 'ffe0a4'
        a.shape([(x-7,214),(x+7,214),(x*.94+6.58,240),(x*.94-6.58,240)],c)
        a.oval(x,211,7,shade(c,.74),8,12)
        a.box(x,214,14,8,c)
        a.oval(x,212,7,c,6,12)
    a.box(0,241,149,5,INK,1)
    a.box(0,243,140,2,GOLD)
    bezel(a,151,49,'381838','f69037',10)
    # Smiling pumpkin bonbon with twisted foil ends.
    for s in [-1,1]:
        x=32*s
        a.shape([(s*19,151),(s*36,167),(s*33,159),(s*39,151),(s*34,145),(s*36,135)],PINK)
        a.shape([(s*21,151),(s*36,156),(s*34,146)],'f83366')
        a.star(27*s,177,4,GOLD)
    a.box(-1,173,7,14,'61ce79',2)
    a.oval(0,150,25,'a83524',22)
    for x in [-11,11,0]:
        a.oval(x,152,13,'ff721d' if x else 'ffab28',19)
    for x in [-10,10]:
        a.shape([(x-6,152),(x+5,152),(x,162)],INK)
    a.shape([(-16,147),(-5,144),(-5,140),(1,140),(1,144),(16,147),(9,138),(0,136),(-9,138)],INK)
    a.z=11.2
    for i in range(-2,3):
        x=i*18
        y=51+5*cos(i*2)
        a.line([(x-5,27),(x,y)],2.8,PALE)
        c=[PINK,MINT,GOLD,AQUA,ROSE][i+2]
        a.oval(x,y,10,INK)
        a.oval(x,y,8,c)
        a.line([(x+t*.54*cos(t),y+t*.54*sin(t)) for t in [j*.43 for j in range(29)]],1.65,WHITE)


def potion(a):
    shell(a,'2a164a','43206c','d89866','f7ce77',64)
    a.z=11.2
    for s in [-1,1]:
        a.line([(s*70,27),(s*70,186)],2.5,PURPLE)
        for y in [53,105,157]:
            a.star(70*s,y,6,PALE)
            a.star(70*s,y,3,ROSE)
    a.oval(0,224,15,GOLD)
    a.oval(5,228,13,'43206c')
    for s in [-1,1]:
        a.star(25*s,211,5,PALE)
        a.star(39*s,198,3,PINK)
    bezel(a,151,51,'1b123e','a674d6')
    for angle in angles(16):
        a.star(cos(angle)*45.5,151+sin(angle)*45.5,3.2,GOLD)
    a.oval(0,143,26,'c9bdfb',25)
    a.oval(0,143,23,'4b2186',22)
    a.box(0,168,20,23,'ccb6ff',3)
    a.box(0,166,14,18,'502899')
    a.box(0,182,16,10,'d28441',1)
    a.box(0,184,16,2,GOLD)
    a.box(0,176,25,6,'ffb2ef',2)
    a.box(-1,177,20,1.8,WHITE)
    a.shape([(-22,147),(-13,149),(0,145),(12,150),(22,146),(21,135),(13,125),(0,121),(-13,125),(-21,135)],'f01b95')
    a.line([(-22,147),(-13,149),(0,145),(12,150),(22,146)],3,'ff92da')
    a.line([(-18,140),(-14,132),(-9,129)],3.5,WHITE)
    for x,y,r in [(6,136,5),(-5,156,3),(16,161,2),(-21,171,4),(22,176,2)]:
        a.oval(x,y,r,PINK)
        a.oval(x-1,y+1,r*.4,WHITE)
    for s in [-1,1]:
        a.star(32*s,152,6,MINT)
        a.star(25*s,124,4,GOLD)
    a.z=11.3
    # Amethyst cluster.
    for x,y,w in [(-30,48,8),(30,50,8),(-15,59,10),(16,55,10),(0,70,13)]:
        a.shape([(x-w,32),(x-w,y-9),(x,y),(x+w,y-9),(x+w,32)],'a054ec')
        a.shape([(x-w,32),(x-w,y-9),(x,y),(x,32)],'7544cf')
        a.shape([(x-w,y-9),(x,y),(x+w,y-9),(x,y-15)],'e2b5ff')
    a.box(0,31,83,4,BRASS)
    a.star(3,57,6,WHITE)


def angles(n):
    return [i*tau/n for i in range(n)]

def fish(a,x,y,k,c):
    def part(pts,tone):
        a.shape([(x+k*u,y+abs(k)*v) for u,v in pts],tone)
    part([(-10,0),(-27,13),(-24,0),(-27,-13)],c)
    part([(-10,8),(-5,17),(6,14),(12,6)],c)
    a.oval(x,y,abs(k)*19,c,abs(k)*12)
    for u in [-9,4]:
        part([(u-4,10),(u,11),(u+3,1),(u-1,-10),(u-5,-10),(u-2,1)],WHITE)
    a.oval(x+k*11,y+abs(k)*2,abs(k)*3.6,INK)
    a.oval(x+k*12,y+abs(k)*3,abs(k)*1.4,WHITE)
    part([(0,1),(-9,-1),(-6,-6)],shade(c,.72))


def sea(a):
    shell(a,'103456','197589','e79546','affeef',35)
    bezel(a,157,56,'122b65','ee9347',12)
    for s in [-1,1]:
        a.line([(s*70,28),(s*70,186)],3,AQUA)
        for y in [46,86,126,166]:
            a.gem(s*70,y,4,BRASS)
    for y in [222,230]:
        a.line([(x,y+3*sin(x*.23)) for x in range(-30,31,2)],2.6,MINT)
    a.z=14.3
    a.oval(0,157,44,'155998')
    a.oval(0,161,40,'16a6bf',39)
    a.shape([(-34,177),(-16,196),(-1,199),(-23,164)],'49d7e4')
    a.shape([(-42,148),(-32,156),(-13,142),(5,133),(25,151),(41,145),(34,131),(15,117),(0,113),(-20,119),(-33,129)],'18468a')
    for s in [-1,1]:
        for i in range(3):
            x=s*(30-i*6)
            a.line([(x,124+4*(2-i)),(x-3*s,134),(x+2*s,142+i*2),(x,147+i*3)],3.8,MINT if i%2 else '009584')
    fish(a,1,164,1.18,'ff691f')
    fish(a,0,136,-.52,'ffcb39')
    for x,y,r in [(-15,187,4),(23,179,3),(30,185,2),(30,151,3),(-31,142,2)]:
        a.oval(x,y,r,'c6fffc')
        a.oval(x,y,r*.55,'2679b9')
    a.z=11.2
    for i in range(3):
        a.line([(x,33+i*12+3*sin(x*.19+i)) for x in range(-42,43,2)],3.3,[TEAL,'34c1cf','adf9e4'][i])
    a.oval(0,50,20,TEAL)
    a.oval(0,60,5,GOLD)
    a.oval(0,60,2,TEAL)
    a.box(0,48,4,23,GOLD)
    a.box(0,54,19,3,GOLD)
    a.line([(-14,46),(-10,41),(0,37),(10,41),(14,46)],4,GOLD)


def sew(a):
    shell(a,'722c42','cb576d','ffc080','ffebcc',18)
    a.z=11.25
    patches=['eb8f93','8c2f54','b03a56','b96a53']
    for s in [-1,1]:
        for y in range(32,182,10):
            a.box(70*s,y,2,6,PALE)
    for i in range(6):
        for j in range(8):
            x,y=i*17-42.5,93+j*17
            a.box(x,y,16,16,patches[(i*3+j*5)%4])
            a.line([(x-6,y-6),(x+6,y+6)],1.6,shade(patches[(i*3+j*5)%4],1.23))
    for x in range(-48,50,7):
        for y in [89,217]:
            a.box(x,y,4,1.7,PALE)
    for i in range(-5,6):
        a.oval(i*10,226,6,'fff0ba',7,12)
        a.oval(i*10,224,2,'ab344f',n=8)
    a.box(0,231,112,5,PALE)
    # Padded scalloped rosette and a large four-hole button.
    for t in angles(18):
        a.oval(43*cos(t),155+43*sin(t),9,'ffdbac',n=12)
    a.oval(0,155,45,'751c45')
    for t in angles(30):
        a.oval(42*cos(t),155+42*sin(t),1.6,PALE,n=6)
    a.oval(0,155,38,'9e343c',z=17,d=7)
    a.z=17
    for r,y,c in [(37,158,'ffe9c0'),(33,157,'ffb16d'),(28,157,'ba4c41'),(26,155,'ff8652')]:
        a.oval(0,y,r,c,n=32)
    for x in [-10,10]:
        for y in [145,165]:
            a.oval(x,y,6.3,'90343b')
            a.oval(x,y,4.8,INK)
    a.line([(-10,145),(10,165)],4.7,'fff3d6')
    a.line([(10,145),(-10,165)],5.4,'ce4560')
    a.line([(10,145),(-10,165)],3.2,'fff7e8')
    a.z=11.3
    for i,c in enumerate([MINT,PINK,'ffcb5e']):
        x=(i-1)*27
        a.box(x,47,20,27,c,3)
        for j in range(4):
            a.line([(x-10,36+j*6),(x+10,40+j*6)],2,shade(c,.74))
        for y in [32,63]:
            a.box(x,y,25,5,PALE,1)


def arcade(a):
    shell(a,'291952','17152e','43dbfe','ff4689',5)
    for s in [-1,1]:
        a.box(70*s,104,5,155,ROSE,1,11,2)
        for y in range(36,178,17):
            a.box(70*s,y,5,4,INK,0,11.3)
    a.box(0,227,160,38,INK,6,14,8)
    a.z=14.3
    for w,h,c in [(153,32,ROSE),(148,27,'42185d')]:
        a.box(0,227,w,h,c,3)
    for i in range(-3,4):
        a.star(i*20,227,10-abs(i),GOLD if i%2==0 else PINK,5,.5)
    for w,h,c in [(109,99,INK),(105,94,'6a30a4'),(99,88,'20c9f5'),(95,84,INK),(87,76,'211648')]:
        a.box(0,156,w,h,c,9)
    for y in range(124,190,5):
        a.box(0,y,81,1.6,'372064')
    # Pixel prize alien and its two satellite tokens.
    for j,row in enumerate(['00100000100','00010001000','00111111100','01111111110',
                            '11100100111','11111111111','10111111101','10100000101','00011011000']):
        for i,pixel in enumerate(row):
            if pixel=='1':
                a.box((i-5)*5.9,180-j*5.9,5.95,5.95,[PALE,GOLD,'ff9850','ff5085'][min(3,j//2)])
    for s in [-1,1]:
        a.star(32*s,180,5,MINT)
        a.star(25*s,131,3,WHITE)
    a.box(-4,100,78,17,INK,3,16,6)
    a.z=16
    for x,c in [(0,ROSE),(12,AQUA),(24,GOLD)]:
        a.gem(x,100,5,c)
    a.line([(-24,98),(-30,114)],4,WHITE)
    a.gem(-30,115,8,'ff2658')
    a.z=11.2
    a.box(0,47,80,40,INK,4)
    for y in range(34,61,6):
        a.box(-14,y,39,2,'7547a7')
    a.box(22,47,21,30,'ff476e',2)
    a.box(22,47,14,22,INK,2)
    a.box(22,47,4,14,GOLD)

def books(a):
    shell(a,'46252d','215243','d69349',GOLD,43)
    a.z=11.1
    for s in [-1,1]:
        for i in range(10):
            x,y=s*70,34+i*15
            a.line([(x-4*s,y-6),(x+4*s,y+5)],2,GREEN)
            a.oval(x+3*s,y+7,4,'7bb646',6,8)
            a.oval(x-3*s,y+1,4,'449655',5,8)
    a.shape(arch(48,98,222,46),BRASS)
    a.shape(arch(45,101,219,43),INK)
    a.shape(arch(41,106,215,39),'19423f')
    for i in range(7):
        t=i*pi/6
        a.line([(0,171),(40*cos(t),171+42*sin(t))],1.5,'a57939')
    a.oval(0,173,22,'e8963b')
    a.oval(0,174,18,'ffd774')
    for s in [-1,1]:
        a.shape([(0,124),(s*39,134),(s*39,174),(0,163)],BERRY)
        a.shape([(0,129),(s*34,138),(s*34,179),(s*17,178),(0,170)],'ffdc93')
        a.shape([(0,135),(s*18,142),(s*32,142),(s*32,180),(s*14,178),(0,171)],'fff0bc')
        for j in range(4):
            a.line([(s*6,143+j*7),(s*16,147+j*7),(s*28,148+j*7)],1.9,'b76742')
    a.box(0,151,3,43,BRASS)
    a.shape([(9,145),(9,119),(14,125),(19,119),(19,148)],'d9394d')
    a.star(0,197,6,WHITE)
    for s in [-1,1]:
        a.star(27*s,118,4,GOLD)
    a.box(0,46,92,47,INK,3)
    for j,c in enumerate(['b94146','21806b','d9773f','5c3878','a13242','258595','ce672a','44864d']):
        h=[35,40,34,29,41,36,33,38][j]
        x=-38.5+j*11
        a.box(x,26+h/2,10,h,c,1)
        for y in [31,26+h-6]:
            a.box(x,y,9,2,GOLD)
        a.box(x,24+h/2,4,6,PALE)
    a.box(0,25,103,6,'78412b',1,13,3)
    a.box(0,28,99,1.8,GOLD,z=13.1)


def alice(a):
    shell(a,'2a192d','67183c','eb4b94','feadca',49)
    for s in [-1,1]:
        for y in range(39,187,29):
            a.shape([(s*70,y-10),(s*75,y),(s*70,y+10),(s*65,y)],ROSE)
            a.star(s*70,y,4,'ffbfda')
    a.oval(0,216,13,'ffe4ef')
    a.oval(5,220,12,'67183c')
    for s in [-1,1]:
        a.star(s*21,208,5,PINK)
        a.star(s*35,201,3,WHITE)
    bezel(a,150,50,'381636','cb508a')
    for t in angles(18):
        a.oval(cos(t)*45,150+sin(t)*45,2.1,PINK,n=8)
    for s in [-1,1]:
        for k,c in [(1,'ff92c5'),(.80,DARK)]:
            a.shape([(s*x*k,150+y*k) for x,y in [(9,4),(21,16),(42,19),(36,8),
                     (38,-2),(30,0),(25,-10),(20,-7),(17,-15),(10,-6)]],c)
    heart(a,0,151,22,DARK)
    heart(a,0,152,18,ROSE)
    heart(a,0,154,14,'aa1249')
    a.star(-8,161,5,WHITE)
    a.oval(0,155,4,PINK)
    a.shape([(-1,154),(-4,144),(4,144),(1,154)],PINK)
    for x,y in [(0,117),(0,180),(-24,128),(24,128)]:
        a.star(x,y,5,'ec78c4')
    a.z=11.3
    for x in range(-39,45,18):
        a.box(x,48,9,50,INK)
        a.box(x+6,48,2,50,PINK)
    for y in range(30,70,18):
        a.box(0,y,90,9,INK)
        a.box(0,y+6,90,1.7,PINK)
    # Choker buckle.
    a.box(0,48,108,14,DARK)
    a.oval(0,48,16,INK)
    a.oval(0,48,12,'eee0ff')
    a.oval(0,48,9,INK)
    heart(a,0,48,6,ROSE)


def home(a):
    shell(a,'40222a','743929','bb753f','eaa252',19)
    a.shape(arch(46,126,222,42),INK)
    a.shape(arch(43,129,219,39),BRASS)
    a.shape(arch(40,132,216,36),'485592')
    a.oval(0,179,30,'f58e58')
    a.oval(0,176,22,'ffd675')
    a.shape([(-40,164),(-28,178),(-12,167),(10,152),(31,181),(40,173),(40,132),(-40,132)],'39707a')
    a.shape([(-40,166),(-17,155),(0,149),(13,153),(40,169),(40,132),(-40,132)],'1b3b4a')
    for x,h in [(-31,32),(-17,19),(17,23),(31,38)]:
        for i in range(3):
            y=136+h*.27*i
            w=(10-i*2)
            a.shape([(x-w,y),(x,y+h*.53),(x+w,y)],'1a2336')
    for x in [-24,0,24]:
        a.box(x,170,2.4,78 if x else 93,INK)
    for y in [141,184]:
        a.box(0,y,82,2.7,INK)
    a.z=11.4
    a.box(0,96,54,18,INK,3,12,3)
    a.box(0,96,50,14,BRASS,2,12.3)
    a.box(0,96,40,6,INK,1,12.45)
    a.box(0,99,45,3,GOLD,0,13,1)
    # Deadbolt and draped chain anchored to the jamb.
    a.box(50,149,10,19,INK,2,13,5)
    a.box(50,149,7,16,BRASS,1,13.4)
    a.box(68,151,9,12,INK,1,13,5)
    a.z=13.6
    a.gem(46,130,5,GOLD)
    a.gem(68,151,4,BRASS)
    for i in range(8):
        x=50+i*2.5
        y=150-4*sin(pi*i/7)
        a.oval(x,y,2.2,INK,1.9,8)
        a.oval(x,y,1.65,PALE,1.3,8)
    a.z=11.4
    for x in [-30,0,30]:
        a.box(x,48,26,48,'482326',2,11.5)
        a.box(x,48,21,42,'9e5537',2,12,1)
        a.box(x,48,17,38,'75372b',2,12.1)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    doors=[
        ('halloween_candy_door',sweet,GOLD,ROSE),
        ('potion_pantry_door',potion,BRASS,PURPLE),
        ('aquarium_door',sea,BRASS,AQUA),
        ('button_tin_door',sew,GOLD,'ff9961'),
        ('arcade_vault_door',arcade,AQUA,ROSE),
        ('cozy_bookshop_door',books,BRASS,GOLD),
        ('alice_door',alice,'dfabca',ROSE),
        ('hallway_door',home,BRASS,GOLD)]
    for i,(name,draw,c,theme) in enumerate(doors):
        art=Relief()
        draw(art)
        knob(art,c,theme)
        obj=art.save(name)
        obj.location=((i%4-1.5)*2.15,3.6*(i//4),0)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/doors.blend'),compress=True)


if __name__=='__main__':
    build()
