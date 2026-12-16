"""Moonlit reef. Run with Blender --background --factory-startup --python art_pipeline/reef.py.
One body and one rigid eye mesh per fish. Atlas bands also encode fin weights for Godot.
Coordinates in this file are millimetres (tailward, up, across).
"""
import math
import struct
import zlib
from pathlib import Path
from math import cos, sin, pi, sqrt
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
TEX = ROOT / "assets/textures/aquarium"
MODELS = ROOT / "assets/models/aquarium"
# snout, tail root, height radius, breadth radius, eye radius, eye station
SPEC = {
    "clownfish":   (-205,111, 89,57,22,.169),
    "blue_tang":   (-201,119,103,46,20,.178),
    "golden_koi":  (-226,122, 74,48,17,.155),
    "neon_tetra":  (-176, 91, 48,35,15,.167),
    "angelfish":   (-178, 80,114,38,19,.185),
    "pufferfish":  (-181,100,120,106,28,.185),
    "crimson_betta":(-220,37, 62,36,17,.179),
    "parrotfish":  (-218,130, 94,56,20,.188),
    "goldfish":    (-197, 66,103,78,24,.186),
    "phantom_koi": (-232,107, 70,46,18,.163),
}
# dorsal, flank, belly, inner veil, outer veil, piping, highlight
PALETTES = [
    "a62827 ff7919 ffe0a1 90223a ff7516 21152e fff8de",
    "25217c 2668fb 70dcff 643234 ffd120 160f41 fff57b",
    "ed6917 ffc945 fff3c6 f49d14 fff7cc ba481d fff696",
    "211451 2954b0 72faff 3632ae 10d9ff 202666 ccffff",
    "e99c36 fff4d7 cbb8f3 673058 ffd16a 211432 fffddf",
    "c46721 ffc524 fff5d6 d65712 ffbe1f 773035 fff9cf",
    "311236 b31c4e ff6675 601155 fa164f 300d37 ffa69f",
    "165b8e 17ce9a 7fffbc 163684 1dd7a0 2c1c6e ffd758",
    "e74311 ff9729 fff7d5 f0300b ffa833 af2925 fffde4",
    "100d30 452483 ab79ff 201049 8150e7 301455 f6d6ff"
]
SWATCH = "180e27 fffbed ff745e ffc34a 822235 402056 fff3ab 83fffa fc75bc bb87ff 206885".split()


def rgb(s):
    return np.array(list(bytes.fromhex(s)), dtype=float)


def mix(a,b,t):
    return a+(b-a)*np.clip(t,0,1)[...,None]


def save_png(path,data):
    def block(tag,b):
        return struct.pack(">I",len(b))+tag+b+struct.pack(">I",zlib.crc32(tag+b))
    h,w,_ = data.shape
    raw = b"".join(b"\0"+row.tobytes() for row in np.clip(data,0,255).astype('uint8'))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"+block(b'IHDR',struct.pack(">IIBBBBB",w,h,8,2,0,0,0))
                     +block(b'IDAT',zlib.compress(raw,9))+block(b'IEND',b''))


def paint(i,path):
    dark,mid,belly,base,edge,ink,light = map(rgb,PALETTES[i].split())
    y,x = np.mgrid[:512,:512]+.5
    u = np.clip((x-8)/496,0,1)
    v = np.clip((126-y)/116,-1,1)
    c = mix(mix(dark,mid,(.97-v)*1.48),belly,(-v-.17)*1.56)

    def mark(mask,col):
        c[mask]=rgb(col) if isinstance(col,str) else col

    def dot(a,b,w,h,col):
        mark(((u-a)/w)**2+((v-b)/h)**2<1,col)

    def sparkle(a,b,w,h,col):
        mark((abs((u-a)/w)**.56+abs((v-b)/h)**.56)<1,col)

    if i==0:
        for a,w in ((.305,.054),(.598,.069),(.895,.041)):
            band=abs(u-a-.041*v+.033*np.cos(4*v+8*a))
            mark(band<w+.025,ink)
            mark(band<w,"fff8e1")
        dot(.57,.22,.102,.288,ink)
        dot(.569,.218,.077,.232,"fff8e1")
    elif i==1:
        mark((v>.54-.82*u+.29*np.sin(u*6.1)) & (u>.23-.09*v),ink)
        dot(.505,.425,.169,.229,"2e8dfa")
        mark((u>.72+.239*abs(v)) & (v<.1),ink)
        mark(u>.88+.135*abs(v),edge)
        mark((u<.40)&(abs(v-.19+1.8*(u-.19))<.116),ink)
        sparkle(.513,.414,.053,.173,"a8f9ff")
    elif i==2:
        for a,b,w,h in [(.16,.94,.09,.45),(.38,.69,.115,.49),(.49,.34,.087,.44),
                        (.692,.86,.114,.44),(.79,.36,.097,.43),(.915,.677,.1,.45)]:
            dot(a,b,w,h,"ec4818")
        for a,b in [(.342,.18),(.68,.462),(.762,-.16),(.534,.73),(.88,.023)]:
            dot(a,b,.027,.112,"542039")
        for a in [.32,.52,.81]:sparkle(a,.61,.039,.185,"fffdd6")
    elif i==3:
        mark((u>.422-.14*v)&(v<.21),"ff1449")
        mark(abs(v-.18+.11*np.cos(u*5.3))<.24,"111648")
        mark(abs(v-.18+.11*np.cos(u*5.3))<.163,"06eeff")
        mark(abs(v-.23+.11*np.cos(u*5.3))<.06,"dfffff")
    elif i==4:
        for a,w in [(.147,.054),(.421,.071),(.69,.092),(.939,.056)]:
            band=abs(u-a+.089*v-.035*np.cos(4*v))
            mark(band<w+.016,"a05b47")
            mark(band<w,ink)
            sparkle(a+.027,.13,.042,.136,light)
        mark(v>.9,edge)
    elif i==5:
        line=-.088+.092*np.sin(10*u)
        mark(v<line,"fff4d6")
        for row in range(3):
            for j in range(6):
                a=.304+.126*j+.054*(row%2)
                dot(a,.197+.321*row+.042*np.sin(14*a),.026,.069,"71332a")
        dot(.17,.151,.139,.328,"b05223")
        dot(.178,.15,.115,.276,"ffe990")
    elif i==6:
        mark((u<.28-.087*v)&(v>-.64),"401338")
        for j in range(3):
            ridge=.16+j*.27+.125*np.cos(5*u+j*.85)
            mark((u>.255)&(abs(v-ridge)<.076*(1-u)+.019),"fc4668")
        for j in range(6):sparkle(.345+.103*j,.2+.133*np.sin(j*2),.028,.156,"ffe595")
    elif i==7:
        for j,col in enumerate(["ffe391","ff476d","2253a6"]):
            mark(abs(v-(.4-j*.32+.16*np.cos(u*9+j*.64)))<.081,col)
        dot(.165,.206,.106,.32,"16255c")
        dot(.164,.211,.089,.253,"ffb024")
        mark((u<.33)&(abs(v+.432-.073*np.sin(21*u))<.046),"ea2879")
    elif i==8:
        mark((v<-.162+.17*np.sin(10*u)) | (abs(u-.3+.085*v)<.039),"fffbe6")
        dot(.384,.64,.128,.324,"e94111")
        dot(.805,.383,.097,.355,"e0460c")
        for a in [.358,.558,.72]:sparkle(a,.37+.168*np.cos(a*16),.041,.148,"fffad8")
    else:
        mark(v<-.468+.19*np.sin(8*u),"8353d7")
        mark(abs(v+.433-.17*np.sin(8*u))<.03,"ffa4f4")
        dot(.468,.237,.086,.39,"ffdf92")
        dot(.493,.32,.074,.336,"351865")
        for a,b,w in [(.307,.46,.039),(.61,.47,.039),(.783,.067,.052),(.922,.44,.028)]:
            sparkle(a,b,w,w*5.44,"fff6d4")
        for j in range(38):
            dot(.238+.743*((j*.618)%1),.25+.68*np.sin(j*4.22),.005,.023,"eaccff")
    # Pearl-edged scales, gill seam, blush and cheek freckles.
    b=(v+1)*5.
    r=((u*15+(np.floor(b)%2)*.5)%1)-.5
    arc=(b%1)-.81+2.62*r*r
    zone=(u>.321)&(u<.904)&(v>-.54)&(v<.73)
    c=mix(c,rgb('fff9c1'),zone*(abs(arc)<.067)*.193)
    c=mix(c,ink,zone*(abs(arc-.11)<.061)*.18)
    c=mix(c,ink,(abs(u-.314+.064*(v+.004)**2)<.008)*(abs(v)<.55)*.59)
    c=mix(c,rgb('ff6683'),np.exp(-(((u-.172)/.076)**2+((v+.203)/.139)**2))*.8)
    for a,b in [(.185,-.151),(.219,-.237),(.233,-.135)]:
        dot(a,b,.011,.033,"fff6dd")
    # Veil atlas: radiating rays, scallops, contrasting double hems and pearl tips.
    t=np.clip((y-260)/166,0,1)
    f=u*12
    q=t+.028*np.cos(f*2*pi)
    veil=mix(base,edge,t*1.48)
    veil=mix(veil,ink,(.5+.5*np.cos(2*pi*f))**4*(.5-.24*t))
    veil=mix(veil,light,(abs(f%1-.304)<.058)*.47)
    if i in [2,6,8,9]:
        veil=mix(veil,light,(q-.64)*2.55)
    veil[q>.828]=ink
    veil[q>.899]=light
    veil[q>.965]=ink
    veil[((f%1-.5)**2+((t-.734)*4)**2)<.03]=light
    c[y>250]=veil[y>250]
    # Eye dome. The iris is an illuminated crescent under an ink pupil.
    a=(x-49)/35
    b=(476-y)/35
    rad=np.sqrt(a*a+b*b)
    iris=mix(rgb("351130"),light,(-b+.03)*1.48)
    eye=mix(iris,ink,(rad-.71)*11)
    eye[rad>.807]=rgb("170e2a")
    eye[(rad>.813)&(rad<.888)]=light
    eye[(a+.091)**2+(b-.138)**2<.575**2]=rgb("160d26")
    eye[(a+.318)**2+(b-.33)**2<.214**2]=rgb("fffdff")
    eye[(a-.24)**2+(b-.071)**2<.089**2]=rgb("fffde1")
    eye[(a-.31)**2+(b+.49)**2<.084**2]=rgb("fffdef")
    c[y>434]=eye[y>434]
    for j,col in enumerate(SWATCH):
        c[436:,107+36*j:143+36*j]=rgb(col)
    save_png(path,c)

class Mesh:
    def __init__(self):
        self.verts=[]
        self.uv=[]
        self.faces=[]

    def pt(self,pos,uv):
        x,y,z=pos
        self.verts.append((z*.001,-x*.001,y*.001))
        self.uv.append((uv[0]/512,1-uv[1]/512))
        return len(self.verts)-1

    def grid(self,n,m,fn,flip=False,loop=False):
        rows=[[fn(i/n,2*pi*j/m if loop else j/m) for j in range(m+int(not loop))] for i in range(n+1)]
        for row,nxt in zip(rows,rows[1:]):
            for j in range(m):
                k=(j+1)%len(row)
                face=(row[j],row[k],nxt[k],nxt[j])
                self.faces.append(face[::-1] if flip else face)

    def obj(self,name,mat):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts,[],self.faces)
        mesh.update()
        layer=mesh.uv_layers.new()
        for l in mesh.loops:
            layer.data[l.index].uv=self.uv[l.vertex_index]
        for poly in mesh.polygons:
            poly.use_smooth=True
        obj=bpy.data.objects.new(name,mesh)
        mesh.materials.append(mat)
        bpy.context.collection.objects.link(obj)
        return obj

    def orb(self,center,axes,col=None,tilt=0):
        def point(u,a):
            r=sin(pi*u)
            px,py=r*cos(a),r*sin(a)
            x,y,z=center
            uv=(49+35*px,476-35*py) if col is None else sw(col)
            return self.pt((x+axes[0]*px,y+axes[1]*py,z+axes[2]*cos(pi*u)+tilt*px),uv)
        self.grid(10 if col is None else 6,20 if col is None else 10,point,True,True)

    def strand(self,path,col,n=9,sides=6):
        def pt(t,a):
            x,y,z,r=path(t)
            p=path(min(1,t+.01))
            q=path(max(0,t-.01))
            dx,dy,dz=np.subtract(p[:3],q[:3])
            vec=np.array([dx,dy,dz])
            v=np.cross(vec,[0,0,1] if abs(dx)+abs(dy)>.01 else [1,0,0])
            v/=np.linalg.norm(v)
            w=np.cross(v,vec)/np.linalg.norm(vec)
            return self.pt((x,y,z)+r*(v*cos(a)+w*sin(a)),sw(col))
        self.grid(n,sides,pt,False,True)


def sw(n):
    return (125+n*36,474)


def smooth(points,t):
    x=max(0,min(1,t))*(len(points)-1)
    j=min(len(points)-2,int(x))
    f=x-j
    a,b,c,d=[np.asarray(points[min(max(k,0),len(points)-1)]) for k in range(j-1,j+3)]
    return b+.5*f*(c-a+f*(2*a-5*b+4*c-d+f*(3*(b-c)+d-a)))


def sculpt(i,sid):
    head,end,h,w,er,eye=SPEC[sid]
    body,eyes=Mesh(),Mesh()
    def profile(u):
        # Rounded forehead to a slim caudal peduncle.
        shape=[.02,.675,.932,1,.954,.819,.622,.394,.252,.215]
        if i in [2,3,9]:shape=[.021,.599,.863,.971,1,.916,.743,.549,.351,.25]
        if i==4:shape=[.018,.461,.805,.954,1,.925,.734,.52,.319,.206]
        if i in [5,8]:shape=[.022,.698,.913,.995,.988,.901,.702,.43,.207,.148]
        rad=smooth(shape,u)
        if u<.11112:
            # Round the nose into the cheek with a vertical tangent at the lips.
            t=u*9
            rad=shape[1]*sqrt(max(0,1-(1-t)**1.55)) if t<1 else rad
        ctr=h*((.102 if i!=8 else .223)*sin(pi*u*1.47)-.066*(1-u)+.083*u)
        if i==5:ctr=h*(.031+.036*cos(u*2*pi))
        return head+(end-head)*u,ctr,h*rad,w*rad**.895

    def side(u,v,s):
        x,y,r,d=profile(u)
        return x,y+v*r,s*d*sqrt(max(0,1-v*v))

    def surface(u,a):
        x,y,r,d=profile(u**1.43)
        return body.pt((x,y+r*sin(a),d*cos(a)),(8+496*u**1.43,126-116*sin(a)))
    body.grid(25,20,surface,False,True)

    def veil(n,m,fn,count=12,flip=False):
        def pt(u,t):
            x,y,z=fn(u,t)
            # Keep UV chords connected to the same pleats along the whole length.
            return body.pt((x,y,z),(8+496*u*count/12,260+166*t))
        body.grid(n,m,pt,flip)

    # Fin edges are designed as profiles, then swept out from embedded roots.
    tails=[
        [(199,61),(223,49),(232,0),(223,-49),(199,-61)],
        [(247,84),(215,39),(207,2),(215,-37),(247,-84)],
        [(281,115),(251,67),(205,32),(175,0),(212,-36),(252,-71),(262,-96)],
        [(202,70),(190,50),(153,19),(137,0),(155,-16),(192,-44),(201,-65)],
        [(186,85),(201,48),(191,1),(197,-49),(175,-78)],
        [(175,63),(201,46),(210,3),(201,-46),(179,-64)],
        [(110,146),(172,139),(214,110),(240,67),(250,6),(246,-57),(216,-106),(172,-138),(93,-156)],
        [(259,86),(225,69),(201,31),(196,-4),(202,-46),(224,-75),(251,-90)],
        [(194,115),(238,92),(199,51),(147,13),(209,-33),(251,-74),(214,-101),(158,-103)],
        [(305,127),(261,117),(207,66),(166,10),(194,-34),(266,-89),(284,-141)]
    ]
    for s in ([-1,1] if i==8 else [0]):
        def tail(u,t):
            tx,ty=smooth(tails[i],u)
            corr=cos(u*24*pi)
            scallop=1-(.009 if i not in [6,8,9] else .027)*corr
            x=end-21+(tx-end+21)*t*(1+(scallop-1)*t)
            y=(1-t)*h*.17*(1-2*u)+ty*t*(1+(scallop-1)*t)
            z=(3+5*(i in [6,8,9]))*t*sin(24*pi*u+1.5*t)+s*t*(46+20*sin(pi*u))
            return x,y,z
        veil(72,8,tail)

    # Swept dorsal, anal and trailing veil fins.
    crests=[
        [(-146,47),(-89,113),(-24,121),(17,96),(54,93),(103,57),(109,12)],
        [(-141,61),(-68,125),(4,134),(82,105),(135,51),(105,17)],
        [(-125,45),(-53,107),(24,98),(104,54),(116,15)],
        [(-56,31),(-2,82),(63,64),(48,22)],
        [(-112,58),(-41,154),(68,241),(48,160),(56,104),(85,48),(76,15)],
        [(18,67),(68,102),(114,80),(85,13)],
        [(-124,45),(-41,121),(44,158),(121,152),(154,118),(103,68),(31,7)],
        [(-149,45),(-87,112),(-26,124),(68,118),(137,87),(147,49),(118,12)],
        [(-135,66),(-80,138),(17,163),(11,106),(41,59),(52,18)],
        [(-134,44),(-51,103),(55,122),(144,117),(98,70),(82,17)]
    ]
    for sign in [1,-1]:
        if sign<0 and i not in [4,6,9]:
            path=[(-28,-.49*h),(30,-.99*h),(end-15,-.72*h),(end-26,-.17*h)]
        elif sign<0 and i==9:
            path=[(-46,-39),(34,-91),(132,-115),(88,-49),(70,-18)]
        else:path=[(x,y*sign) for x,y in crests[i]]
        start,end_u=(.109,.94) if sign>0 or i in [4,6] else (.49,.91)
        def crest(u,t):
            x,y,r,d=profile(start+(end_u-start)*u)
            tx,ty=smooth(path,u)
            ruffle=sin(20*pi*u)*t*t
            return (x+(tx-x)*t, (y+sign*r*.56)*(1-t)+ty*t+ruffle*(6 if i==6 else 2),
                    t*(3 if i not in [6,9] else 7)*cos(20*pi*u+.7*t))
        veil(40,7,crest,10,sign<0)

    for s in [-1,1]:
        x,y,z=side(eye,.175,s)
        eyes.orb((x,y,z-s*er*.025),(er,er*1.043,.65*er),tilt=s*er*(.42 if i==5 else .18))
        # Smile follows the surface of the snout rather than a floating decal.
        def smile(t):
            px,py,pz=side(.002+.085*t,.051-.126*sin(pi*t)+.031*t,s)
            return px-1.,py,pz+s*.86,2.16-1.16*t
        body.strand(smile,0)
        if i in [2,9]:
            for j in [0,1]:
                def whisker(t):
                    return (head+13+(52+46*j)*t**1.6,-11-43*t-15*sin(pi*t)+j*9,
                            s*(16+22*t+6*j+11*sin(pi*t)),2.57-2.23*t)
                body.strand(whisker,6 if i==2 else 9)
        # Paired pectoral fans project out from the flank.
        def fan(u,t):
            x,y,z=side(.351+.07*u,-.115-.236*u,s)
            ax=(.353 if i in [2,6,9] else .246)*(end-head)
            return (x+ax*t*(.53+.49*sin(pi*u)+.035*cos(12*pi*u)),
                    y+t*h*(.21-.651*u-.14*sin(pi*u)),z+s*(t*(38+13*sin(pi*u))+1.9))
        veil(24,6,fan,6,s<0)
        if i in [4,6,9]:
            def streamer(t):
                x,y,z=side(.29,-.62,s)
                return (x+t*(116 if i==4 else 146)+15*sin(t*2*pi),
                        y-t*(164 if i==4 else 72)-31*sin(pi*t),z+s*t*26,5.6*(1-t)+.49)
            body.strand(streamer,6 if i==4 else (2 if i==6 else 9),18)
    if i==5:
        for j in range(5):
            u=.29+.116*j
            x,y,r,d=profile(u)
            for n in range(12):
                a=(n+.42*(j%2))*pi/6
                if sin(a)<-.58 or (abs(sin(a))<.52 and j<2):continue
                def spike(t):
                    return x+t*9,y+sin(a)*(r-3+16*t),cos(a)*(d-3+16*t),6.8*(1-t)+.3
                body.strand(spike,6,2,5)
    elif i==7:
        body.orb((head+6,2,0),(14,11,22),6)
        body.orb((head+7,-12,0),(11,7,19),2)
    else:
        body.orb((head+.6,profile(0)[1],0),(1.8,2.4,3.6),0)
    return body,eyes


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    groups=[]
    for i,sid in enumerate(SPEC):
        path=TEX/f"fish_{sid}.png"
        paint(i,path)
        mat=bpy.data.materials.new(sid)
        mat.use_nodes=True
        tree=mat.node_tree
        tex=tree.nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(path))
        bsdf=tree.nodes.get('Principled BSDF')
        bsdf.inputs['Roughness'].default_value=.47
        tree.links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])
        body,eyes=sculpt(i,sid)
        bpy.ops.object.select_all(action='DESELECT')
        pair=[body.obj('FishBody_'+sid,mat),eyes.obj('FishEyes_'+sid,mat)]
        groups.append(pair)
        for ob in pair: ob.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(MODELS/path.with_suffix('.glb').name),
                                  export_format='GLB',use_selection=True,export_yup=True)
    for i,pair in enumerate(groups):
        for obj in pair:
            obj.location=(0,.67*(2-i%5),.65*(1-i//5))
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/reef.blend'),compress=True)


if __name__=="__main__":
    build()
