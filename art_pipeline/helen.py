"""Regenerate Helen via python art_pipeline/helen.py. Centimetres, +Y up, +Z front.
One vertex-coloured mesh per pivot. Names are shared with HelenNPC.gd.
"""
from functools import lru_cache
from math import cos, sin, pi, sqrt, exp, tau, atan2
from pathlib import Path
import json
import struct

OUT = Path(__file__).resolve().parents[1] / "assets/models/moms_house/helen.glb"


def add(a,b):
    return tuple(x+y for x,y in zip(a,b))


def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))


def mul(a,t):
    return tuple(x*t for x in a)


def mix(a,b,t):
    return add(a, mul(sub(b,a),t))


def cross(a,b):
    x,y,z=a
    u,v,w=b
    return (y*w-z*v,z*u-x*w,x*v-y*u)


def unit(a):
    return mul(a,1/max(1e-12,sqrt(sum(x*x for x in a))))


@lru_cache(None)
def rgb(c):
    if isinstance(c,tuple):
        return c
    return tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))


def blend(a,b,t):
    return mix(rgb(a),rgb(b),max(0,min(1,t)))


def spline(p,steps=4):
    pts=[p[0]]+p+[p[-1]]
    result=[]
    for a,b,c,d in zip(pts,pts[1:],pts[2:],pts[3:]):
        for i in range(steps):
            t=i/steps
            result.append(tuple(y+.5*t*(z-x+t*(2*x-5*y+4*z-w+t*(3*(y-z)+w-x)))
                                for x,y,z,w in zip(a,b,c,d)))
    return result+[p[-1]]


parts=[]


class Part:
    def __init__(self,name,origin=(0,0,0),parent=None):
        self.name,self.origin,self.parent=name,origin,parent
        self.verts,self.col,self.idx=[],[],[]
        parts.append(self)

    def surface(self,rows,wrap=True,reverse=False):
        n=len(rows[0])
        base=len(self.verts)
        for i,row in enumerate(rows):
            for j,(p,col) in enumerate(row):
                self.verts.append(mul(sub(p,self.origin),.01))
                self.col.append(rgb(col))
                if i and (j or wrap):
                    a=base+i*n+j
                    b=base+i*n+(j-1)%n
                    f=[b-n,a-n,b,b,a-n,a]
                    self.idx.extend(f[::-1] if reverse else f)

    def loft(self,profile,col,n=32,steps=3,center=0):
        rows=[]
        for y,w,d,z in spline(profile,steps):
            row=[]
            for i in range(n):
                a=tau*i/n
                p=(center+max(.001,w)*sin(a),y,z+max(.001,d)*cos(a))
                row.append((p,col(a,y) if callable(col) else col))
            rows.append(row)
        self.surface(rows)

    def ball(self,p,r,c,n=12,k=8,roll=0):
        rows=[]
        for j in range(k+1):
            b=pi*(j/k-.5)
            row=[]
            for i in range(n):
                a=tau*i/n
                x,y,z=r[0]*cos(b)*sin(a),r[1]*sin(b),r[2]*cos(b)*cos(a)
                row.append((add(p,(x*cos(roll)-y*sin(roll),x*sin(roll)+y*cos(roll),z)),c))
            rows.append(row)
        self.surface(rows)

    def cord(self,path,r,c,n=8,steps=3,flat=1,ref=(0,0,1)):
        rr=r if isinstance(r,list) else [r]*len(path)
        pts=spline([(*p,w) for p,w in zip(path,rr)],steps)
        rows=[]
        for i,q in enumerate(pts):
            d=unit(sub(pts[min(len(pts)-1,i+1)][:3],pts[max(0,i-1)][:3]))
            if abs(sum(a*b for a,b in zip(ref,d)))>.995:
                ref=(1,0,0) if abs(d[0])<.9 else (0,1,0)
            u=unit(cross(d,ref))
            v=cross(u,d)
            ref=v
            rad=max(.001,q[3])
            row=[]
            for j in range(n):
                a=tau*j/n
                p=add(q[:3],add(mul(u,rad*sin(a)),mul(v,rad*cos(a)*flat)))
                col=c(a,i/(len(pts)-1)) if callable(c) else c
                row.append((p,col))
            rows.append(row)
        self.surface(rows)


def export():
    data=bytearray()
    nodes,meshes,views,accessors=[],[],[],[]
    def put(seq,kind):
        begin=len(data)
        if kind=='VEC3':
            for v in seq:
                data.extend(struct.pack('<fff',*v))
        else:
            data.extend(struct.pack('<%dI'%len(seq),*seq))
        views.append(dict(buffer=0,byteOffset=begin,byteLength=len(data)-begin))
        a=dict(bufferView=len(views)-1,componentType=5126 if kind=='VEC3' else 5125,count=len(seq),type=kind)
        if kind=='VEC3':
            a.update(min=list(map(min,zip(*seq))),max=list(map(max,zip(*seq))))
        accessors.append(a)
        return len(accessors)-1
    for p in parts:
        pos=sub(p.origin,p.parent.origin) if p.parent else p.origin
        node=dict(name=p.name,translation=mul(pos,.01))
        if p.parent:
            nodes[parts.index(p.parent)].setdefault('children',[]).append(len(nodes))
        nodes.append(node)
        if not p.verts:
            continue
        normals=[(0,0,0)]*len(p.verts)
        for i in range(0,len(p.idx),3):
            a,b,c=p.idx[i:i+3]
            normal=cross(sub(p.verts[b],p.verts[a]),sub(p.verts[c],p.verts[a]))
            for j in (a,b,c):
                normals[j]=add(normals[j],normal)
        attrs=dict(POSITION=put(p.verts,"VEC3"),NORMAL=put([unit(n) if any(n) else (0,1,0) for n in normals],"VEC3"),COLOR_0=put(p.col,"VEC3"))
        primitive=dict(attributes=attrs,indices=put(p.idx,"SCALAR"),material=0)
        node['mesh']=len(meshes)
        meshes.append(dict(name=p.name,primitives=[primitive]))
    gltf=dict(asset=dict(version="2.0"),scene=0,scenes=[dict(nodes=[0])],nodes=nodes,meshes=meshes,
              materials=[dict(name='Helen',pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.87))],
              accessors=accessors,bufferViews=views,buffers=[dict(byteLength=len(data))])
    meta=json.dumps(gltf,separators=(',',':')).encode()
    meta+=b' '*(-len(meta)%4)
    OUT.write_bytes(struct.pack('<4sIIII',b'glTF',2,len(meta)+len(data)+28,len(meta),0x4e4f534a)
                    +meta+struct.pack('<I4s',len(data),b'BIN\0')+data)
    print(len(meshes),'meshes',sum(len(p.idx)//3 for p in parts),'triangles')


root=Part("HelenRoot")
body=Part("Body",(0,88,0),root)
head=Part("Head",(0,139,4),body)
eyes=Part("Eyelids",(0,152.7,4),head)
closed=Part("LashesClosed",(0,152.7,4),head)
mouth=Part("Mouth",(0,146.3,13),head)
skin="efba99"
rose="9a5055"
wool="733940"
cream="e0cead"
gold="cc9358"
ink="251822"
dark="211823"


# A single curved surface from jaw through nose and brow. Colour the cheeks,
# nose and eye sockets here so they follow the sculpt from every angle.
profile=spline([
    (141.7,.1,.2,9.4),(142.1,2.35,3.15,7.86),(143.2,4.34,5.84,5.86),
    (145.3,6.79,8.66,3.62),(148.3,8.94,10.04,2.72),(151.8,9.73,10.66,2.45),
    (154.4,9.94,10.75,2.35),(158,10.05,10.59,2.20),(161.1,9.48,9.44,1.94),
    (163.9,7.02,6.75,1.87),(165.4,3.8,3.84,1.8),(165.96,.08,.08,1.8)],6)


def g(x,y,w,h):
    return exp(-((x/w)**2+(y/h)**2))


def shape(x,y,w,d,z):
    ex=abs(x)-4.13
    depth=z+d*sqrt(max(0,1-(x/w)**2))
    depth+=1.41*g(x,y-149.12,1.12,.85)+.91*g(x,y-150.03,1.22,2.52)
    depth+=.36*g(x,y-146.52,2.26,1.06)+.25*g(x,y-143.95,2.14,.99)
    depth+=.36*g(ex,y-150,3.8,1.86)-.429*g(ex,y-152.9,2.54,1.62)
    return depth


def face(x,y,offset=.04):
    for a,b in zip(profile,profile[1:]):
        if a[0]<=y<=b[0]:
            p=mix(a,b,(y-a[0])/(b[0]-a[0]))
            return (x,y,shape(x,*p)+offset)
    raise ValueError(y)


def stroke(part,s,xy,width,col,z=.085):
    part.cord([face(s*x,y,z) for x,y in xy],width,col,6,3,.55)


def portrait():
    rows=[]
    for y,w,d,z in profile:
        row=[]
        for j in range(104):
            a=tau*j/104
            x=w*sin(a)
            front=cos(a)>0
            depth=shape(x,y,w,d,z) if front else z+d*cos(a)
            color=blend(skin,'ca826e',.42*max(0,1-cos(a)))
            if front:
                color=blend(color,'dc766b',.52*g(abs(x)-5.61,y-150,2.97,1.29))
                color=blend(color,'96565a',.53*g(abs(x)-4.33,y-151.45,2.33,.89))
                color=blend(color,'d97163',.52*g(x,y-149.41,1.63,1.03))
                color=blend(color,'ba7169',.46*g(abs(x)-4.47,y-153.8,2.62,1.3))
            row.append(((x,y,depth),color))
        rows.append(row)
    head.surface(rows)
    for s in [-1,1]:
        head.ball((9.47*s,150.68,2.5),(1.21,2.3,1.4),'de967a')
        head.ball((9.95*s,150.64,3.34),(.67,1.46,.72),'b56555')
        head.ball((9.91*s,148.82,3.58),(.39,.446,.349),gold)
        head.ball((9.92*s,148.86,3.83),(.25,.26,.2),'f9e2b9')
        rows=[]
        for k in range(13):
            row=[]
            for j in range(33):
                t=j/32
                v=k/12
                x=1.87+t*4.66
                y=152.48+.22*t+sin(t*pi)**.79*((v-.425)*2.48)
                dome=.353*sin(t*pi)*sin(v*pi)
                white=blend('fff0df','c9a399',max(0,v-.6)*1.67)
                row.append((face(x*s,y,.137+dome),white))
            rows.append(row)
        eyes.surface(rows,False,s<0)
        for r,offset,col in [(1.218,.531,'311e24'),(1.032,.58,'784132'),(.786,.629,'995734'),(.692,.664,'271821')]:
            rows=[]
            for i in range(5):
                row=[]
                for j in range(32):
                    a=tau*j/32
                    x=4.06+r*sin(a)*i/4
                    y=152.867+r*cos(a)*i/4
                    row.append((face(s*x,y,offset-.049*(i/4)**2),col))
                rows.append(row)
            eyes.surface(rows,reverse=s<0)
        for x,y,r in [(s*4.18-.322,153.366,.262),(s*4.15+.433,152.21,.091)]:
            eyes.ball(face(x,y,.753),(r,r,.074),'fff6dd',10,6)
        stroke(eyes,s,[(1.8,152.47),(2.82,153.46),(4,153.91),(5.28,153.8),(6.48,153.02),(7.09,153.22)],
               [.02,.123,.195,.206,.191,.012],ink,.52)
        stroke(eyes,s,[(1.9,152.42),(3.47,151.53),(4.71,151.56),(5.82,151.92),(6.58,152.67)],
               [.001,.064,.075,.097,.14],'733837',.276)
        for j in range(3):
            stroke(eyes,s,[(5.76+j*.25,153.54-j*.195),(6.16+j*.33,153.86-j*.197)],[.118,.004],ink,.55)
        stroke(closed,s,[(1.96,152.46),(3.36,152),(4.7,151.963),(6.23,152.43),(6.82,152.78)],
               [.025,.109,.145,.143,.01],ink,.207)
        stroke(head,s,[(2.15,154.15),(3.76,154.65),(5.62,154.25),(6.57,153.69)],[.01,.064,.067,.014],'9d5f50')
        stroke(head,s,[(1.92,156.45),(2.84,156.39),(4.65,156.16),(5.94,156.01),(7.37,155.36)],
               [.094,.25,.237,.18,.009],'4e302e',.128)
        stroke(head,s,[(3.15,150.99),(4.31,150.89),(5.72,151.22)],[.012,.053,.008],'b56b5c')
        stroke(head,s,[(6.49,152.07),(7.33,151.84)],[.049,.001],'b67160')
        stroke(head,s,[(6.42,151.84),(7.17,151.39)],[.053,.001],'af6457')
        stroke(head,s,[(3.49,150.77),(4.65,150.68),(5.69,151.07)],[.005,.059,.001],'be7865')
        stroke(head,s,[(.43,148.6),(.875,148.538),(1.06,148.671)],[.021,.084,.019],'a35549',.14)
        stroke(head,s,[(1.8,148.29),(2.37,147.48),(2.58,146.74)],[.001,.049,.001],'c27c68')
    stroke(mouth,1,[(-2.18,146.13),(-1,146.48),(0,146.4),(1,146.48),(2.18,146.13)],
           [.03,.212,.16,.212,.03],'a14e4e',.149)
    stroke(mouth,1,[(-2.07,146.12),(-.98,146),(0,145.948),(1,146),(2.07,146.12)],
           [.02,.214,.273,.21,.018],'d8766b',.15)
    stroke(mouth,1,[(-2.24,146.09),(-1.1,146.205),(0,146.19),(1.1,146.205),(2.24,146.09)],
           [.029,.055,.073,.055,.029],'632a34',.25)
    head.ball(face(-6.08,149.71,.061),(.108,.102,.096),'965640',8,5)


def hair():
    def cap(a,t):
        b=t*(1.967-.995*cos(a)+.104*cos(2*a))
        return (11.32*sin(b)*sin(a),154.15+13.31*cos(b),1.51+12.46*sin(b)*cos(a))
    rows=[]
    for i in range(20,-1,-1):
        rows.append([(cap(tau*j/72,i/20),blend(dark,'482b30',.28+.167*cos(8*tau*j/72))) for j in range(72)])
    head.surface(rows)
    for s in [-1,1]:
        for i in range(16):
            a=(.73+i*.129)*s
            path=[cap(a*scl,t) for t,scl in [(.264,.69),(.55,.943),(.769,1.02),(.98,1)]]
            path+=[(s*8.81,152.5,-5.6),(s*6.38,148.74,-8.52),(s*2.14,147.35,-10.371)]
            if i>=7:
                path=path[:3]+[(s*6.61,154.5,-8.43),(s*2.4,147.3,-11)]
            head.cord(path,[.14]+[1.65]*(len(path)-2)+[.225],['332129','241923','432d32','2a1b22'][i%4],8,4,.61)
        for i in range(8):
            x=i*.381
            path=[(-1.7,165.86,6.38-i*.42),(s*(2.92+x*.93)-.97,163.76+i*.163,10.03-i*.527),
                  (s*(6.69+x),159.42+i*.41,10.72-i*.729),(s*(9.03+x*.71),154.26+i*.528,7.51-i*.867),
                  (s*(9.12+x*.87),149.64+i*.27,6.421-i*.903),(s*(10.22+x*.51),145.2+i*.52,5.22-i*.61),
                  (s*(9.08+x*.91),141.71+i*.77,6.49-i*.767)]
            if s==-1:
                path[1]=(-5.51-x,163.86,9.04-i*.466)
                path[2]=(-7.71-x,159.7,9.38-i*.658)
            head.cord(path,[.65,1.92,1.62,1.21,.88,.49,.02],['382329','2c1d26','493136','251921'][i%4],9,4,.694)
            streak=[add(p,(s*.4,.08,d)) for p,d in zip(path,[.47,1.31,1.167,.92,.633,.304,.06])]
            head.cord(streak,[.032,.14,.129,.126,.096,.069,.002],'a79184' if i in (2,4) else '69474a',6,4)
        for i in range(4):
            x=7.91+i*.54
            path=[(s*(x-.7),157.54,8.68-i*.4),(s*x,151.831,8.34-i*.6),
                  (s*(x+1.25),146.9,6.68-i*.59),(s*(x+.57),141.27-i*.53,5.68-i*.63),
                  (s*(x-.38),139.7-i*.45,6.36)]
            head.cord(path,[.1,.29,.248,.136,.005],'372329' if i!=1 else '8c7773',7,4)
        # A few loose silver strands cross the darker locks in front of the ear.
        for i in range(3):
            x=8.3+.41*i
            head.cord([(s*5.41,162.08,10.36),(s*(x-.26),158.32,10.53-i*.26),
                       (s*(x+.62),153.78,8.49-i*.41),(s*(x+.38),149.64,7.79-i*.33),
                       (s*(x+.96),145.66,6.77-i*.39),(s*(x+.48),143.26,6.76-i*.49)],
                      [.01,.076,.115,.109,.076,.003],['857572','b79d8e','675255'][i],6,4)
    for i in range(5):
        path=[(-2.94,165.23+i*.088,8.71-i*.117),(-.93+i*.33,161.153+i*.33,12.93),
              (2.69+i*.56,158.56+i*.35,13.28-i*.333),(6.22+i*.58,156.82+i*.33,11.77-i*.49),
              (8.43+i*.33,154.52+i*.41,9.117-i*.27)]
        head.cord(path,[.27,1.054,.772,.428,.043],['3a252b','211821','523536'][i%3],9,4,.555)
    head.cord([(-2.31,164.51,9.21),(-1.63,160.02,12.724),(-3.4,156.81,13.226),(-3.86,154.91,13.341)],
              [.21,.399,.18,.009],'33222b')
    head.ball((0,147.28,-10.759),(6.13,5.43,5.21),dark,24,14)
    for i in range(13):
        pts=[]
        for k in range(9):
            a=i*tau/13+k*.158
            b=pi*(k/8-.5)
            pts.append((6.01*cos(b)*sin(a),147.37+5.253*cos(b)*cos(a),-10.641+5*sin(b)))
        head.cord(pts,[.04,1.14,1.534,1.768,1.36,1.49,1.345,.89,.018],['463037','392832','60444a','2f2028'][i%4],8,3)
    head.cord([(-6.2,148,-11),(-5.65,152.64,-12.2),(-.67,154,-13.7),(5,151.62,-12.11)],[.21,.45,.46,.18],rose)


def torso():
    body.loft([(123,8,7,1),(130,8.5,6.6,1.3),(134.8,5.5,5.4,2),(138,4.77,4.72,2.56),
               (144,4.97,5.48,3.1),(148,6,6.8,3)],lambda a,y:blend(skin,'9c5143',max(0,y-135)/14))
    # Shell of the cardigan, with a ribbed edge following the opening.
    rings=spline([(73.5,19.75,14.4,-1.54,2.3),(74.2,20.6,14.7,-1.59,2.1),
        (79,20.6,14.8,-1.39,2.42),(81,21.6,15.42,-1.24,2.59),
        (89,21.33,15.51,-1.2,2.2),(103,18.19,13.1,.11,3.49),(110,18.68,13.48,.24,4.07),
        (115,19.08,14.21,1.13,5.3),(119,18.87,14,1.77,5.96),(126,18.4,12.01,1.35,7.02),
        (130,18.98,10.45,1.04,6.93),(132.5,16.64,9.36,.87,6.4),(134.7,10.22,7.52,1.42,5.36),
        (135.93,6.57,6.04,1.76,4.22),(136.13,5.25,5.12,1.77,3.5)],4)
    def coat(r,t):
        y,w,d,z,edge=r
        start=atan2(edge,w)
        a=start+(tau-2*start)*t
        fold=(.19*sin(15*a+y*.11)+.15*cos(22*a-y*.054))*(1 if 79<y<132 else .4)
        return ((w+fold)*sin(a),y+.165*sin(a*5),(d+fold)*cos(a)+z)
    rows=[]
    for r in rings:
        y=r[0]
        row=[]
        for j in range(101):
            u=j/100
            col=blend(wool,'b96559',.39+.157*sin(18*u+y*.04)+.14*cos(52*u*tau))
            if y<79.3:
                col=blend('612f38','aa5454',.37+.37*(j%2))
            row.append((coat(r,u),col))
        rows.append(row)
    body.surface(rows,False)
    # Light undershirt inside the lapels.
    body.loft([(76,15,12.45,-1),(81,18.6,14.15,-1.1),(93,18.27,13.38,-1.16),
               (106,16.8,11.92,.14),(114,17.4,12.7,1.22),(119,17.35,12.91,1.63),
               (126,16.8,11.01,1.14),(130,15.9,9.43,1.13),(132,11,8.27,1.27),
               (133.4,6.05,5.61,1.85),(133.6,4.6,4.4,2)],cream)
    for s in [-1,1]:
        edge=[coat(r,0 if s>0 else 1) for r in rings]
        body.cord(edge,1.416,'652d38',10,1,.72)
        body.cord([add(p,(s*.18,0,.67)) for p in edge],1.051,'ae5c52',9,1,.62)
        body.cord([add(p,(s*.74,0,1.102)) for p in edge],.127,'e49978',6,1)
        for braid in (0,pi):
            line=[]
            for r in rings[4:-9]:
                u=.04+.0055*sin(r[0]*1.29+braid)
                line.append(add(coat(r,u if s>0 else 1-u),(s*.14,0,.15)))
            body.cord(line,.305,'b05f58',6,2)
        # Slightly sagging patch pockets
        pocket=[]
        for r in rings[6:21]:
            row=[]
            for j in range(15):
                u=.032+j*.007
                p=coat(r,u if s>0 else 1-u)
                p=add(p,(s*.48,-.59*sin(j*pi/14),.747))
                row.append((p, 'b9655b' if r==rings[20] else '87434a'))
            pocket.append(row)
        body.surface(pocket,False,s<0)
        body.cord([v[0] for v in pocket[-1]],.474,'b86b57')
        body.cord([(s*4.18,136.71,4.39),(s*4.77,133,8.47),(s*3.53,128.3,11.82),
                   (s*1.693,124.73,13.324),(0,122.99,14.07)],.104,gold)
    body.cord([(-5.04,134.32,7.77),(-3.13,132.09,9.391),(0,131.21,10.503),
               (3.13,132.09,9.391),(5.04,134.32,7.77)],.28,'b59c83')
    for k in (5,12,17,22,28,33):
        x,y,z=coat(rings[k],0)
        body.ball((x,y,z+1.615),(.705,.705,.276),'593136')
        body.ball((x,y,z+1.787),(.529,.531,.161),'cf9360')
    body.ball((0,122.42,14.46),(1.13,1.38,.365),gold,18)
    body.ball((0,122.42,14.711),(.825,1.04,.209),'486e68')
    body.ball((-.27,122.81,14.904),(.147,.18,.065),'fff6d5')


def sleeves():
    # One hand cradles the opposite sleeve. All arm positions are relative
    # to the shoulder, so the hands keep contact as the torso breathes.
    for s in [-1,1]:
        hi=1 if s==1 else 0
        path=[(s*13.03,132.82,1.24),(s*16.74,129.15,1.095),(s*18.94,122.1,1.593),
              (s*20.73,112.54,4.65),(s*21.44,105+hi*3,9.98),(s*19.22,100.64+hi*4,14.56),
              (s*13.61,99+hi*7.32,17.099),(s*8.87,99.26+hi*8.81,18.34),
              (s*3.02,100.75+hi*8.81,19.01),(-s*1.2,101.36+hi*8.81,19.82),
              (-s*4.71,102.31+hi*8.81,19.32),(-s*6.04,102.62+hi*8.81,19.35)]
        def knit(a,t):
            return blend('6f3541','ae5953',.482+.12*cos(9*a)+.15*sin(41*t+2*a))
        body.cord(path,[.01,5.68,6.577,6.89,6.73,7.12,6.41,6.68,5.28,5.56,4.48,3.81],knit,22,4)
        cuff=[path[-2],path[-1],(-s*8.62,103.22+hi*8.81,18.962),(-s*9.1,103.29+hi*8.81,18.84)]
        body.cord(cuff,[4.366,4.49,4.12,3.7],lambda a,t:blend('70303e','b9665b',.43+.41*cos(a*14)),28,3,.929)
        body.ball(cuff[-1],(1.04,3.65,3.75),wool)
        y=103.01+hi*7.34
        z=19.19-hi*2.93
        body.cord([(-s*6,y,19.44),(-s*10,y,z),(-s*13.41,y-.04,z-.46),(-s*15.8,y,z-1.24)],
                  [2.56,3.047,3.55,2.843],skin,16,4,.565)
        for i in range(4):
            h=y+2.27-i*1.404
            span=[5.18,6.01,5.61,4.39][i]
            tip=15+span
            body.cord([(-s*14.7,h,z-.9),(-s*17.31,h-.21,z-1.36),
                       (-s*(tip-.52),h-.712,z-2.843),(-s*tip,h-.917,z-3.566),(-s*tip,h-1.171,z-4.41)],
                      [.842,.741,.677,.536,.031],skin,9)
        body.cord([(-s*11,y+1.24,z),(-s*12.7,y+2.58,z+.06),(-s*15.45,y+3.63,z-.79),(-s*16.14,y+3.57,z-1.09)],
                  [1.476,1.28,1.01,.102],skin,10)


def trousers():
    twill='373240'
    for s,tag in ((-1,'L'),(1,'R')):
        x=s*9.44
        thigh=Part('Thigh'+tag,(x,85,0),root)
        calf=Part('Shin'+tag,(x,46,1.13),thigh)
        foot=Part('Foot'+tag,(x,8,.21),calf)
        def cloth(a,y):
            return blend('2a2734','594655',.33+.17*sin(a*10+y*.052)+.11*cos(y*.87+a))
        thigh.loft([(40.5,1.57,2,1.4),(42,5.16,6.68,1.4),(46,7.32,8.29,1.2),
                    (50,7.42,8.39,1),(57,8.07,9.24,.41),(73,9.55,11.05,-.71),
                    (83,9.74,11.47,-1.5),(89,5.46,6.21,-1.33),(90,.21,.21,-1.19)],cloth,26,3,x)
        calf.loft([(7,4.14,3.64,0),(8,5.92,6,0),(10,6.22,6.68,0),(12,6.64,6.34,-.22),
                   (13.62,6.32,6.22,-.47),(16.1,6.98,6.93,-.74),(24,6.33,7.49,-1.13),
                   (34,7.22,8.44,-.68),(41.4,7.492,8.186,.83),(46,7.08,7.74,1.12),
                   (49,5.27,6.64,1.17),(51,1.66,2.63,1.16)],cloth,26,3,x)
        foot.ball((x,6,1.7),(4.79,5.91,7.423),'b09a8d',18)
        foot.loft([(.02,.01,.01,5.61),(.05,4.75,11.81,5.61),(.42,5.41,12.517,5.61),
                   (1.875,5.794,12.846,5.61),(2.45,5.81,12.854,5.61),(2.8,5.48,12.6,5.61),
                   (3.57,5.222,11.335,5.61),(3.62,.01,.01,5.61)],lambda a,y:twill if y<1.95 else 'b06c64',30,2,x)
        foot.ball((x,5.04,10.65),(5.53,4.22,7.947),'874352',26,12)
        foot.cord([(x+5.14*sin(t*pi/16),3.52+5.71*cos(t*pi/16),6.041) for t in range(-8,9)],
                  .815,'d6aa92',9,2)
        foot.ball((x,8.871,12.22),(1.666,.731,1.68),'c49478')


if __name__=='__main__':
    portrait()
    hair()
    torso()
    sleeves()
    trousers()
    export()
