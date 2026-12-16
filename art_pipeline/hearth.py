"""The house at dusk. Run Blender 3.6 in background with -P art_pipeline/hearth.py."""
from pathlib import Path
import sys
from math import sin, cos, pi, tau, copysign, sqrt
from random import Random
import bpy
sys.path.insert(0, str(Path(__file__).parent))
import alice_room as art
from alice_room import Model, ROOT, tint

art.OUT = ROOT/'assets/models/hearth'
art.OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=Random(317)
pick=rng.choice
rnd=rng.uniform
ink='201525'
coal='150f21'
wood='593041'
warm='844534'
oak='9d5a3c'
brass='c7854d'
gold='ffce76'
ivory='ffebbc'
rose='e76b68'
ruby='ae2747'
wine='751f3d'
pine='214648'
teal='357174'
jade='79b8a1'
sky='8bbada'
blue='4a5484'
plum='593353'
lilac='b987aa'
peach='ffb16e'
def power(t,p):
    return copysign(abs(t)**p,t)


class Kit(Model):
    # Pieces are authored facing +Z. Assemble them with local yaw for the house plan.
    def place(self,m,x,y,z,angle=0):
        a=angle*pi/180
        base=len(self.verts)
        for u,v,w in m.verts:
            self.verts.append((x+u*cos(a)-v*sin(a),-z+v*cos(a)+u*sin(a),y+w))
        self.faces.extend(tuple(base+i for i in f) for f in m.faces)
        self.colors.extend(m.colors)

    def ship(self,name):
        ob=self.publish(name)
        i=len(bpy.context.scene.objects)-1
        ob.location=(i%5*6,i//5*5,0)

    def soft(self,x,y,z,w,h,d,c,p=.45,n=16,m=8):
        def pt(i,j):
            a=tau*i/n
            b=pi*(j/m-.5)
            return (x+w*.5*power(cos(a)*cos(b),p),y+h*.5*power(sin(b),p),z+d*.5*power(sin(a)*cos(b),p))
        for j in range(m):
            for i in range(n):
                quad=[pt(i,j),pt(i,j+1),pt(i+1,j+1),pt(i+1,j)]
                self.face(quad[1:] if j==0 else quad[:2]+quad[3:] if j==m-1 else quad,tint(c,.75+.25*j/m))

    def lathe(self,x,z,levels,n=16):
        for (y,r,_),(h,s,c) in zip(levels,levels[1:]):
            for i in range(n):
                u,v=i*tau/n,(i+1)*tau/n
                self.face([(x+r*cos(u),y,z+r*sin(u)),(x+s*cos(u),h,z+s*sin(u)),
                           (x+s*cos(v),h,z+s*sin(v)),(x+r*cos(v),y,z+r*sin(v))],c)

    def ring(self,x,y,z,w,d,r,c,p=.38):
        self.strand([(x+w*power(cos(i*pi/16),p),y,z+d*power(sin(i*pi/16),p)) for i in range(33)],r,c)

    def disc(self,x,y,z,r,h,c,n=24):
        self.tube((x,y-h/2,z),(x,y+h/2,z),r,c,n)

    def leg(self,x,z,h,r):
        self.lathe(x,z,[(h*t,r*s,c) for t,s,c in [(0,.72,ink),(.07,.88,brass),(.16,.63,wood),(.61,.82,warm),(.65,1.1,brass),(.71,.85,wood),(.81,1.25,warm),(.92,.85,wood),(1,1.2,ink)]],10)

    def leaf(self,x,y,z,dx,dy,dz,w,c):
        l=sqrt(dx*dx+dy*dy) or 1
        a,b=dy*w/l,-dx*w/l
        p=(x,y,z);q=(x+dx,y+dy,z+dz)
        mid=(x+dx*.54,y+dy*.54,z+dz*.54+w*.62)
        for side in [-1,1]:
            wing=(x+dx*.48+a*side,y+dy*.48+b*side,z+dz*.48)
            pts=[p,wing,q,mid]
            self.face(pts if side>0 else pts[::-1],tint(c,1 if side>0 else .68))

    def vine(self,x,y,z,h):
        last=(x,y,z)
        for i in range(1,round(h/.073)+1):
            v=(x+.055*sin(i*.78),y-.073*i,z+.015*cos(i))
            self.tube(last,v,.006,pine)
            self.leaf(*v,(-1)**i*rnd(.06,.126),-.118,.023,.054,pick([pine,teal,'4f8361','689665']))
            last=v


def lantern():
    a=Kit()
    a.lathe(0,0,[(-.27,.018,ink),(-.25,.06,brass),(-.22,.022,ink),(-.09,.022,wood),(-.065,.175,brass),(-.033,.228,ink),(-.013,.24,brass),(0,.32,wood)],24)
    a.lathe(0,0,[(-.88,.004,ink),(-.806,.04,brass),(-.77,.024,ink),(-.74,.109,brass),(-.716,.119,ink),(-.59,.247,peach),(-.56,.255,brass),(-.422,.192,ivory),(-.401,.21,brass),(-.38,.20,ink),(-.314,.065,warm),(-.274,.04,brass)],12)
    for i in range(12):
        s,c=sin(tau*i/12),cos(tau*i/12)
        a.strand([(r*s,y,r*c) for r,y in [(.119,-.717),(.254,-.574),(.204,-.391),(.065,-.31)]],.008,wood)
        a.soft(.249*s,-.578,.249*c,.034,.052,.034,gold,1,8,4)
    a.ship('gaslight')


def millwork(length,spans,style):
    a=Kit()
    for y,h,d,c in [(3.55,.1,.175,ink),(3.492,.034,.132,oak),(3.46,.03,.107,brass),(3.406,.08,.081,wood),(3.356,.025,.09,ink)]:
        a.box(0,y,d/2,length,h,d,c)
    for left,right in spans:
        w=right-left
        x=(left+right)*.5
        a.box(x,.5,.018,w,1,.034,wood)
        for y,h,d,c in [(.07,.14,.086,ink),(.153,.03,.091,warm),(.182,.028,.074,oak),(.91,.061,.061,warm),(.966,.048,.081,ink),(1.01,.044,.096,oak),(1.04,.016,.081,brass)]:
            a.box(x,y,d*.5,w,h,d,c)
        n=max(1,round(w/.74))
        for i in range(n):
            u=left+(i+.5)*w/n
            a.box(u,.535,.036,w/n-.076,.604,.014,ink)
            a.frame(u,.535,.051,w/n-.101,.566,.02,.022,warm)
            a.box(u,.535,.048,w/n-.16,.489,.019,'623342' if style else '48303d')
            a.poly([(u-.051,.54),(u,.635),(u+.051,.54),(u,.445)],.06,brass)
            a.oval(u,.54,.063,.019,.031,wood)
    return a


def arch(w):
    a=Kit()
    half=w/2
    for sign in [-1,1]:
        x=sign*(half+.105)
        a.box(x,1.37,0,.22,2.74,.36,wood)
        for i in [-1,0,1]:
            a.box(x+.056*i,1.44,.19,.033,2.26,.041,oak if i else brass)
        for y,h,width,d,c in [(.19,.38,.29,.45,ink),(.38,.046,.31,.47,brass),(.444,.09,.266,.425,warm),(2.52,.08,.265,.415,brass),(2.61,.108,.32,.45,wood),(2.68,.056,.36,.48,oak)]:
            a.box(x,y,0,width,h,d,c)
        a.star(x,.214,.232,.093,gold)
        for j in range(10):
            def pt(i,k=0):
                t=i*pi/20
                return (sign*(half-.57+(.57+k)*cos(t)),2.13+(.52+k)*sin(t))
            a.poly([pt(j),pt(j+1),pt(j+1,.17),pt(j,.17)],.2,wood,.40)
            for k,c in [(0,oak),(.115,brass)]:
                a.tube((*pt(j,k),.208),(*pt(j+1,k),.208),.021,c)
        a.box(sign*(half-.22),2.718,0,.56,.137,.343,wood)
    for y,h,d,c in [(2.7,.1,.38,ink),(2.77,.051,.435,oak),(2.836,.084,.46,wood),(2.9,.052,.48,brass)]:
        a.box(0,y,0,w+.62,h,d,c)
    for s in [-1,1]:
        a.oval(0,2.804,s*.235,.161,.144,ink)
        a.star(0,2.8,s*.242,.122,gold)
    return a


def picture(a,x,y,z,w,h,kind):
    b=Kit()
    b.box(0,0,0,1,1,.063,ink)
    for i,(d,c) in enumerate([(.044,oak),(.057,brass),(.048,ink),(.064,gold)]):
        b.frame(0,0,d,1-.044*i,1-.044*i,.025,.023,c)
    b.box(0,0,.037,.821,.821,.019,['50366b','1e3e53','9a425d','38546a'][kind%4])
    b.oval(-.11,.125,.049,.193,.193,peach if kind%2==0 else ivory,28)
    for i in range(11):
        u=rnd(-.38,.38)
        b.star(u,rnd(.034,.365),.05,rnd(.008,.029),gold)
    for j,c in enumerate([plum,pine,ink]):
        for i in range(8):
            u=-.41+i*.1025
            v=.07*sin(i*1.4+j+kind*3)-.02-j*.09
            v2=.07*sin((i+1)*1.4+j+kind*3)-.02-j*.09
            b.poly([(u,-.41),(u,v),(u+.1025,v2),(u+.1025,-.41)],.052+.002*j,c)
    for i in range(11):
        u=rnd(-.357,.357)
        b.poly([(u-.05,-.39),(u,rnd(-.2,.19)),(u+.05,-.39)],.057,coal)
    if kind%3==0:
        for u,v in [(-.03,.018),(.11,.158),(.235,.07)]:
            b.box(u,v-.19,.061,.125,.38,.006,coal)
            b.poly([(u-.08,v),(u,v+.18),(u+.08,v)],.067,coal)
            for i in [-1,1]:b.box(u+.022*i,v-.062,.068,.016,.051,.004,gold)
    else:
        # A black cat watching the moon.
        b.oval(.118,-.32,.062,.112,.216,coal)
        b.oval(.11,-.13,.067,.125,.094,coal)
        for s in [-1,1]:
            b.poly([(.11+s*.115,-.137),(.11+s*.115,.022),(.11,-.111)],.069,coal)
            b.oval(.11+s*.052,-.126,.071,.021,.013,gold)
        b.strand([(.15,-.36,.069),(.3,-.33,.069),(.333,-.228,.069),(.306,-.185,.069)],.018,coal)
    b.verts=[(u*w,v,t*h) for u,v,t in b.verts]
    a.place(b,x,y,z)


def architecture():
    a=millwork(18.2,[(-9.1,-6.04),(-3.96,-1.54),(.54,2.96),(5.04,9.1)],0)
    for x in [-7.23,-2.57,1.94,6.93]:
        for dx in [-.69,.69]:
            a.box(x+dx,2.2,.028,.028,2.28,.042,brass)
        for y in [1.125,3.252]:a.box(x,y,.028,1.4,.025,.042,brass)
        picture(a,x,2.19,.062,.894,1.152,int(x*3))
        for s in [-1,1]:a.star(x,2.2+s*.79,.065,.112,gold)
    a.ship('gallery')
    a.verts=[(-x,y,z) for x,y,z in a.verts]
    a.faces=[f[::-1] for f in a.faces]
    a.ship('gallery_left')
    a=Kit()
    # The right wall is a separate run because the doors are offset from center.
    for side in [1,-1]:
        b=millwork(1.68,[(-.84,.84)],0)
        picture(b,0,2.15,.05,.77,1.03,1 if side<0 else 2)
        a.place(b,side*1.86,0,0)
    a.place(millwork(2.04,[],0),0,0,0)
    a.ship('bed_surround')
    a=Kit()
    for y,h,d,c in [(3.52,.16,.26,ink),(3.414,.06,.21,warm),(3.368,.036,.16,brass)]:
        a.box(0,y,0,5.4,h,d,c)
    for s in [-1,1]:
        a.box(2.564*s,2.2,0,.16,2.35,.178,wood)
        a.box(2.474*s,2.2,0,.03,2.35,.08,brass)
        for z in [-.1,.1]:
            a.strand([(s*(2.49-.8*(1-cos(i*pi/22))),2.55+.83*sin(i*pi/22),z) for i in range(12)],.045,oak)
            a.strand([(s*(2.47-.7*(1-cos(i*pi/22))),2.61+.78*sin(i*pi/22),z) for i in range(12)],.016,gold)
        for y in [1.11,2.56,3.28]:a.box(s*2.55,y,0,.25,.105,.28,brass)
    a.ship('rib')
    arch(2.6).ship('portal')
    for name,w in [('west',8.1),('north',6.6),('east_end',3.2),('south',5.3),('cheek',1.4),('lintel',2.6)]:
        millwork(w,[] if name=='lintel' else [(-w/2,w/2)],1).ship(name)
    millwork(8.1,[(-4.05,.54),(2.56,4.05)],1).ship('entry_wall')
    a=Kit()
    a.lathe(0,0,[(0,.24,ink),(.05,.243,wood),(.084,.21,brass),(.13,.13,warm),(.23,.093,wood),(.29,.14,brass),(.52,.142,wine),(.553,.198,brass),(.58,.235,wood)])
    a.disc(0,.6,0,.233,.04,oak)
    a.ship('jar_stand')
    lantern()

def seating():
    for single in [False,True]:
        a=Kit()
        base,body,lite,pipe=('592735','a44c33','be6840','ec9952') if single else ('172133','25505b','38717a','77b2a4')
        w=.96 if single else 2.16
        for s in [-1,1]:
            for d in [-.34,.34]:a.leg(s*(w/2-.035),d,.212,.058)
        a.soft(0,.28,-.03,w+.22,.33,.97,base,.24)
        a.box(0,.188,.44,w+.08,.046,.04,oak)
        a.box(0,.194,-.497,w-.046,.037,.019,oak)
        a.frame(0,.809,-.541,w-.38,.62,.014,.016,body)
        a.soft(0,.742,-.354,w+.2,1.21 if single else .937,.31,body,.36)
        a.soft(0,.82,-.48,w-.2,.77,.129,base,.38)
        for s in [-1,1]:
            x=w*.5*s
            a.soft(x,.507,0,.298,.586,1,body,.57)
            a.soft(x,.746,.02,.323,.232,1.033,lite,.66)
            a.oval(x,.673,.504,.115,.142,body,24)
            for j in range(15):
                v=j*pi/7
                a.oval(x+.083*cos(v),.673+.115*sin(v),.51,.008,.009,brass,8)
        for s in ([0] if single else [-1,1]):
            x=0 if single else .46*s
            width=.726 if single else .923
            a.soft(x,.491,.117,width,.209,.787,lite,.401)
            a.ring(x,.522,.117,width*.497,.39,.007,pipe)
            h=.79 if single else .597
            a.soft(x,.554+h*.48,-.175,width,h,.251,lite,.55)
            for u in [-1,0,1]:
                for v in [-1,1]:
                    a.oval(x+u*width*.29,.554+h*(.48+.173*v),-.048,.017,.014,body)
                    a.oval(x+u*width*.29,.554+h*(.48+.173*v),-.044,.007,.007,pipe)
        if single:
            a.soft(0,.316,.476,.745,.265,.12,body,.33)
            a.soft(0,1.156,-.06,.674,.299,.172,body,.55)
            a.tube((.577,.28,.28),(.68,.528,.24),.016,brass)
            a.soft(.676,.533,.24,.072,.089,.108,ink)
            # Folded newspaper and tortoiseshell reading glasses
            for i in range(5):a.box(-.48,.862+i*.004,.22,.24,.004,.349,ivory if i%2==0 else 'cdb295')
            a.box(-.48,.881,.086,.206,.002,.037,ink)
            for i in range(3):
                for j in range(14):
                    a.box(-.55+i*.07,.882,.126+j*.017,rnd(.04,.063),.003,.007,wood)
            a.box(-.523,.885,.186,.118,.003,.131,blue)
            for s in [-1,1]:
                a.ring(-.48+s*.046,.904,.238,.041,.029,.004,ink,.86)
                a.tube((-.48+s*.086,.904,.227),(-.48-s*.049,.903,.142),.004,ink)
            a.box(-.48,.905,.229,.019,.005,.006,brass)
            a.ship('recliner')
            continue
        a.soft(.59,.722,.153,.55,.364,.43,'ffe1b7',.66)
        a.soft(-.592,.818,.128,.474,.485,.295,ruby,.58)
        a.star(-.59,.832,.282,.125,peach)
        # Tailored tartan drops over the rolled seat edge and pools on the floor.
        path=[(-.044,.61),(.124,.636),(.29,.631),(.43,.618),(.507,.59),(.545,.534),(.56,.41),(.562,.297),(.595,.147),(.642,.062),(.731,.04),(.82,.055),(.905,.032)]
        def fabric(i,j):
            z,y=path[j]
            u=i/48
            bulge=.025*sin(u*7*pi+j*.29)+.009*cos(u*18*pi+j*.31)
            return (-.64+u*.94-.014*j+.034*sin(j*.55),y+bulge*(1 if j<5 or j>8 else .17)+.026*(1-u),z+bulge+.044*sin(u*5+j*.22))
        for j in range(len(path)-1):
            for i in range(48):
                c=('a21f41' if i%12<6 else '5a1c39') if j%4<2 else ('591331' if i%12<6 else ink)
                if i%12==3:c='e98366'
                a.face([fabric(i,j),fabric(i,j+1),fabric(i+1,j+1),fabric(i+1,j)],c)
                if j%3==1:a.tube(fabric(i,j),fabric(i+1,j),.004,peach,4)
        for i in range(36):
            x,y,z=fabric(i*48/36,12)
            a.tube((x,y,z),(x+.014,.024,z+.086),.006,pick([rose,peach,ruby]))
        # Alice's floppy-eared rabbit
        x=.797
        a.soft(x,.774,.342,.231,.278,.178,lilac)
        for s in [-1,1]:
            a.soft(x+s*.079,1.087,.306,.086,.315,.081,plum)
            a.soft(x+s*.079,1.091,.34,.043,.23,.027,rose)
            a.soft(x+s*.085,.666,.439,.107,.088,.131,plum)
        a.soft(x,.946,.342,.275,.23,.209,plum,.82)
        for s in [-1,1]:
            a.oval(x+s*.056,.95,.444,.024,.026,ink)
            a.oval(x+s*.055,.957,.449,.01,.009,ivory)
            a.soft(x+s*.107,.76,.391,.076,.118,.079,plum)
        a.oval(x,.919,.451,.017,.01,rose)
        a.ship('sofa')


def tables():
    a=Kit()
    for s in [-1,1]:
        for t in [-1,1]:a.leg(s*.548,t*.227,.394,.049)
    a.soft(0,.145,0,1.16,.036,.51,wood,.24)
    for x in [-.315,.11]:
        for i in range(3):
            a.box(x,.185+.035*i,0,.34,.034,.32,pick([plum,teal,ruby]))
            a.box(x,.186+.035*i,.162,.3,.019,.009,ivory)
    a.soft(0,.376,0,1.226,.112,.591,wood,.27)
    a.soft(0,.415,0,1.38,.046,.732,brass,.22)
    a.soft(0,.443,0,1.4,.054,.748,warm,.24)
    a.ring(0,.47,0,.647,.319,.006,brass,.23)
    for x,z in [(-.446,.12),(-.278,-.131)]:
        a.lathe(x,z,[(.47,.051,wood),(.49,.052,ivory),(.52,.058,ruby),(.563,.065,rose),(.612,.073,ivory),(.622,.078,gold)])
        a.disc(x,.614,z,.07,.009,'a04e25')
        for i in range(5):
            a.ring(x+rnd(-.024,.024),.621,z+rnd(-.025,.025),.024,.012,.003,gold,.88)
        for i in range(7):a.soft(x+rnd(-.044,.044),.626,z+rnd(-.034,.034),.01,.01,.014,pick([jade,ruby]),.44,6,4)
        for s in [-1,1]:a.tube((x,.61,z),(x+.024+s*.022,.791,z-.065),.0045,ivory)
        a.star(x,.544,z+.065,.024,gold)
    a.disc(-.06,.48,.156,.093,.013,ink)
    a.soft(-.06,.551,.156,.148,.147,.149,pine,.48)
    a.disc(-.06,.625,.156,.069,.007,ivory)
    a.disc(-.06,.63,.156,.063,.006,wood)
    a.strand([(-.116-.059*sin(i*pi/10),.556-.046*cos(i*pi/10),.156) for i in range(11)],.012,pine)
    # An open wirebound sketchpad, ink cat and rough thumbnail marks
    a.box(.156,.481,-.093,.428,.022,.279,ink)
    for x in [.055,.257]:
        a.box(x,.497,-.093,.193,.017,.258,ivory)
    for j in range(10):a.box(.156,.509,-.19+j*.022,.044,.007,.006,wood)
    a.disc(.053,.508,-.092,.058,.004,plum)
    for i in [-1,1]:
        a.face([(.05+i*.053,.51,-.11),(.05+i*.057,.51,-.169),(.05,.51,-.125)],ink)
        a.face([(.05,.51,-.125),(.05+i*.057,.51,-.169),(.05+i*.053,.51,-.11)],ink)
        a.disc(.053+i*.024,.511,-.093,.01,.002,gold)
    for i in range(6):a.box(.241,.507,-.173+.015*i,rnd(.058,.138),.002,.004,brass)
    a.tube((.208,.515,.008),(.335,.515,-.132),.007,'ffb331')
    a.soft(.491,.482,-.079,.097,.038,.235,ink,.29)
    for i in range(6):
        for j in [-1,0,1]:a.disc(.491+j*.022,.504,-.162+i*.032,.008,.007,ruby if i==0 else lilac,8)
    for i in range(3):
        a.soft(.498+.038*i,.5,.104+i*.05,.09,.065,.086,ivory,.83,7,5)
        a.soft(.123+.077*i,.494,.207-i*.02,.079,.036,.053,[rose,teal,blue][i])
    a.ship('coffee')
    a=Kit()
    for i in [-1,1]:
        for j in [-1,1]:a.leg(.19*i,.19*j,.45,.031)
    a.soft(0,.46,0,.47,.15,.46,wood,.24)
    a.soft(0,.547,0,.53,.046,.49,oak,.24)
    a.frame(0,.46,.233,.42,.12,.02,.016,brass)
    a.oval(0,.46,.263,.021,.019,gold)
    a.box(0,.721,0,.218,.302,.045,ink)
    a.frame(0,.721,.034,.21,.296,.024,.012,brass)
    for y in [.661,.788]:
        a.box(0,y,.034,.17,.122,.008,ivory)
        a.box(0,y,.039,.158,.108,.006,rose if y<.7 else blue)
        for i,c in [(-1,ink),(1,warm)]:
            x=i*.037
            a.oval(x,y,.043,.036,.046,c)
            a.oval(x,y-.003,.045,.027,.031,ivory if i<0 else peach)
            for s in [-1,1]:a.oval(x+s*.012,y,.047,.004,.004,ink)
            a.oval(x,y-.015,.049,.009,.008,ruby)
    a.ship('photo')
    a=Kit()
    a.lathe(0,0,[(0,.209,ink),(.053,.212,wood),(.071,.153,brass),(.14,.061,wood),(.34,.031,brass),(1.27,.021,warm),(1.31,.054,brass),(1.35,.044,ink),(1.55,.019,brass)])
    for i in range(32):
        def pt(j,top):
            t=j*tau/32
            r=(.18 if top else .329)-.014*(j%2)
            return (r*cos(t),1.85 if top else 1.491-.023*cos(t*8),r*sin(t))
        a.face([pt(i,0),pt(i,1),pt(i+1,1),pt(i+1,0)],peach if i%2==0 else ivory)
        a.tube(pt(i,0),pt(i+1,0),.009,brass)
        if i%2==0:
            a.tube(pt(i,0),pt(i,1),.005,warm)
            u,v,w=pt(i,0)
            a.soft(u,v-.029,w,.024,.059,.024,gold,1,6,4)
    a.disc(0,1.845,0,.18,.025,brass)
    a.disc(0,1.519,0,.291,.016,ivory)
    a.ship('lamp')

def media():
    a=Kit()
    for i in [-1,1]:
        for j in [-1,1]:a.leg(i*.889,j*.201,.179,.058)
    for y in [.172,.579]:
        a.soft(0,y,0,2.113,.086,.631,warm,.18)
        a.box(0,y,.32,2.012,.014,.01,brass)
    a.box(0,.381,-.28,2,.364,.03,ink)
    for s in [-1,1]:
        x=.72*s
        a.box(x,.382,0,.57,.358,.579,wood)
        a.frame(x,.38,.301,.501,.312,.031,.018,oak)
        for j in range(-7,8):a.box(x+j*.028,.38,.304,.012,.266,.021,warm)
        a.oval(x-s*.153,.38,.326,.022,.022,gold)
        for j in range(3):
            a.box(.29,.243+.061*j,.101,.219,.051,.339,[rose,teal,plum][j])
            a.box(.29,.243+.061*j,.273,.139,.016,.009,ivory)
    a.box(-.138,.303,.1,.506,.166,.357,ink)
    a.box(-.185,.329,.282,.319,.045,.011,coal)
    a.box(.042,.3,.284,.056,.024,.011,jade)
    a.strand([(.05,.244,.281),(.081,.237,.394),(.11,.08,.43),(.194,.02,.46),(.28,.015,.5)],.009,ink)
    a.soft(.33,.043,.51,.197,.076,.099,coal,.58)
    for i in range(2):a.disc(.372+i*.02,.08,.51,.008,.006,ruby)
    a.soft(0,.675,0,1.081,.109,.45,ink,.36)
    a.soft(0,1.14,0,1.41,.929,.601,wood,.247)
    a.soft(0,1.14,.101,1.342,.868,.47,oak,.223)
    a.soft(-.109,1.14,.264,1.058,.819,.234,ink,.261)
    a.soft(-.109,1.14,.324,.983,.757,.137,'191c32',.37)
    for y in [1.402,1.223]:
        a.oval(.53,y,.349,.084,.084,ink,20,.028)
        a.oval(.53,y,.357,.068,.068,brass,20)
        a.box(.53,y,.367,.019,.104,.017,ink)
    for j in range(12):a.box(.522,.816+j*.024,.345,.179,.012,.015,ink)
    a.oval(.526,1.12,.35,.018,.014,rose)
    a.soft(0,1.627,0,.279,.111,.245,ink)
    for s in [-1,1]:
        p=(.449*s,2.043+.095*s,0)
        a.tube((0,1.65,0),p,.012,ink)
        a.soft(*p,.044,.044,.044,brass)
    a.ship('console')
    a=Kit()
    for x in [-.72,.72]:
        a.box(x,1.19,0,.103,2.38,.488,wood)
        a.box(x,1.19,.246,.051,2.24,.023,oak)
        for y in [.16,2.22]:a.box(x,y,.25,.107,.046,.033,brass)
    a.box(0,1.18,-.212,1.46,2.24,.057,ink)
    for j in range(6):
        y=.12+j*.426
        a.box(0,y,0,1.44,.065,.46,warm)
        a.box(0,y,.231,1.398,.015,.012,brass)
        if j==5:continue
        x=-.649
        while x<(.52 if j!=2 else -.133):
            w=rnd(.046,.106)
            h=rnd(.227,.354)
            x+=w*.5
            c=pick([plum,wine,rose,pine,teal,blue,lilac,brass,'835351','62376e'])
            a.box(x,y+.04+h/2,-.012,w,h,.254,c)
            a.soft(x,y+.04+h*.5,.119,w,h,.061,c,.31,8,5)
            for v in [.071,h-.012,h+.008]:a.box(x,y+v,.15,w*.88,.009,.006,gold)
            a.box(x,y+h*.594,.152,.015,.071,.006,ivory)
            x+=w*.5+.006
    a.box(0,2.337,0,1.66,.129,.54,wood)
    a.box(0,2.401,0,1.681,.026,.547,brass)
    a.box(.159,1.029,.057,.375,.028,.28,brass)
    a.box(.159,1.05,.057,.336,.015,.251,wood)
    a.box(.159,1.063,.057,.066,.015,.198,ink)
    for j in range(3):a.vine(.58+j*.08,2.44,.294,.44+j*.193)
    a.soft(.62,2.54,.059,.333,.284,.353,pine)
    for j in range(18):
        a.leaf(.61,2.63,.09,rnd(-.45,.32),rnd(-.11,.33),rnd(-.03,.25),.072,pick([jade,teal,pine]))
    a.ship('library')


def entry():
    a=Kit()
    a.box(0,.013,.47,1.38,.024,.715,'623840')
    for j in range(27):a.box(0,.028,.155+j*.024,1.31,.005,.011,oak)
    for j in range(5):
        b=Kit()
        b.box(0,0,0,.261,.008,.143,[ivory,peach,'ecd0ab',lilac,'ff9196'][j])
        b.box(.092,.005,-.041,.037,.002,.039,ruby)
        for i in range(3):b.box(-.027,.006,.012*i,.115,.002,.004,wood)
        a.place(b,rnd(-.19,.122),.037+j*.009,rnd(.339,.611),rnd(-28,27))
    for j in range(2):
        b=Kit()
        b.soft(0,.053,.028,.162,.092,.324,coal,.44)
        b.soft(0,.11,.028,.154,.116,.301,ink,.59)
        b.soft(0,.233,-.039,.144,.296,.165,ink,.35)
        b.disc(0,.382,-.037,.078,.02,coal)
        for i in range(6):
            for s in [-1,1]:
                b.tube((.041*s,.16+i*.032,.057),(-.041*s,.19+i*.032,.057),.004,lilac)
        b.box(0,.323,.061,.079,.029,.017,brass)
        a.place(b,-1.27+j*.225,0,.378,8+j*12)
    a.soft(-1.32,1.915,.081,.987,.175,.088,wood,.3)
    for i in range(3):
        x=-1.65+i*.33
        a.strand([(x,1.91,.112),(x,1.846,.212),(x,1.934,.243)],.015,brass)
    a.soft(-1.561,1.299,.197,.511,.853,.243,'312339',.5)
    a.soft(-1.561,1.745,.182,.403,.451,.281,ink,.73)
    a.oval(-1.561,1.733,.315,.132,.136,coal)
    for s in [-1,1]:
        a.soft(-1.561+s*.243,1.295,.239,.161,.715,.179,ink,.49)
        a.tube((-1.56+s*.051,1.625,.326),(-1.56+s*.07,1.431,.339),.006,ivory)
    a.oval(-1.56,1.317,.331,.087,.078,rose)
    for s in [-1,1]:a.oval(-1.56+s*.035,1.335,.335,.021,.023,coal)
    a.box(-1.56,1.249,.331,.098,.054,.008,rose)
    a.ring(-.99,1.893,.212,.052,.05,.005,brass,1)
    for i in range(2):
        a.oval(-.994+i*.034,1.853,.213,.024,.024,gold)
        a.box(-.994+i*.034,1.808,.213,.014,.084,.012,brass)
    a.ship('arrival')
    a=Kit()
    a.oval(0,0,.094,.406,.406,wood,48,.126)
    for r,z,c in [(.369,.103,brass),(.343,.108,ink),(.308,.114,ivory)]:
        a.oval(0,0,z,r,r,c,48)
    for i in range(60):
        t=i*tau/60
        a.oval(.272*sin(t),.272*cos(t),.118,.013 if i%5==0 else .005,.013 if i%5==0 else .005,wood,8)
    for v,l,r in [(17,.234,.009),(16.4167,.161,.016)]:
        a.tube((0,0,.129),(l*sin(v*tau/60),l*cos(v*tau/60),.129),r,ink)
    a.oval(0,0,.147,.023,.023,ruby)
    a.verts=[(x,v+.193,y+2.2) for x,v,y in a.verts]
    for s in [-1,1]:
        for t in [-1,1]:a.leg(.729*s,.178*t,.617,.046)
    a.soft(0,.71,0,1.719,.25,.47,wood,.19)
    a.soft(0,.877,0,1.841,.094,.531,oak,.23)
    for s in [-1,1]:
        a.frame(.416*s,.713,.238,.766,.181,.022,.019,brass)
        a.oval(.416*s,.71,.267,.029,.029,gold)
    for i in range(4):a.box(-.437,.949+i*.053,0,.327,.051,.299,[ruby,pine,brass,plum][i])
    a.lathe(.55,0,[(.92,.103,pine),(.982,.129,teal),(1.141,.161,jade),(1.256,.067,teal),(1.315,.074,gold)])
    for i in range(12):
        x=.54+rnd(-.274,.274)
        y=rnd(1.48,1.78)
        a.tube((.55,1.26,0),(x,y,0),.006,pine)
        a.leaf(x,y,0,rnd(-.165,.151),.174,.05,.056,teal)
        a.soft(x,y,0,.132,.116,.117,pick([rose,ruby,lilac]),.76,8,5)
    a.ship('hall_table')

def tree():
    a=Kit()
    a.disc(0,.016,0,.754,.032,wine,40)
    a.ring(0,.041,0,.716,.716,.014,brass,1)
    a.disc(0,.21,0,.112,.42,wood)
    for j in range(10):
        y=.37+j*.211
        r=.714-j*.065
        a.lathe(0,0,[(y,r*.73,ink),(y+.375,r*.23,pine)],16)
        for i in range(19):
            u=(i+j*.438)*tau/19
            d=r*rnd(.86,1.019)
            def pt(q,b,t):
                return (d*b*cos(u+q),y+t,d*b*sin(u+q))
            c=pick([pine,'27564b','306358','254643','357455'])
            crest=pt(0,.25,.425)
            for k in range(5):
                lo=pt((k-2)*.092,.96-abs(k-2)*.056,rnd(-.027,.048))
                hi=pt((k-1.0)*.092,.927-abs(k-1)*.065,rnd(-.068,.02))
                mid=pt((k-1.5)*.092,.7,.216)
                a.face([crest,mid,lo],c)
                a.face([crest,hi,mid],tint(c,.86))
                a.face([lo,mid,hi],tint(c,1.14))
    for i in range(141):
        t=i/140
        ang=t*tau*7
        r=.718-.64*t
        p=(r*cos(ang),.464+2.005*t,r*sin(ang))
        if i:a.tube(last,p,.006,brass,5)
        if i%3==1:
            x,y,z=p
            a.tube(p,(x,y-.067,z),.009,brass,6)
            a.soft(x,y-.101,z,.097,.109,.097,pick([ruby,rose,gold,ivory,blue]),1,10,6)
            a.oval(x+.015,y-.079,z+.044,.009,.011,ivory,6)
        last=p
    a.box(-.125,.165,.649,.409,.262,.348,blue)
    a.box(-.125,.283,.649,.426,.063,.369,'7485b4')
    a.box(-.125,.179,.649,.05,.284,.374,gold)
    a.box(-.125,.179,.649,.435,.282,.044,gold)
    for s in [-1,1]:a.ring(-.125+s*.051,.341,.649,.065,.048,.012,gold,.94)
    a.box(.42,.067,.584,.383,.088,.391,warm)
    for s in [-1,1]:
        a.box(.42+.187*s,.137,.584,.017,.13,.39,oak)
        a.box(.42,.137,.584+.19*s,.39,.13,.016,oak)
    a.box(.42,.12,.584,.352,.02,.354,wine)
    for i in range(10):
        def star(j):
            r=.163 if j%2==0 else .075
            return (.42+r*sin(j*pi/5),.14,.584+r*cos(j*pi/5))
        a.face([star(i),star(i+1),(.42,.216,.584)],gold if i%2 else brass)
    a.ship('fir')


def window():
    a=Kit()
    a.frame(0,0,.031,2.33,2.19,.145,.127,wood)
    a.frame(0,0,.118,2.145,1.997,.03,.026,brass)
    a.box(0,0,.082,.064,2.035,.094,warm)
    a.box(0,.313,.082,2.156,.056,.094,warm)
    a.box(0,-1.116,.137,2.56,.091,.365,oak)
    a.tube((-1.636,1.225,.248),(1.636,1.225,.248),.022,brass,12)
    for side in [-1,1]:
        a.soft(side*1.641,1.225,.248,.111,.093,.093,gold,.88)
        def drape(i,j):
            v=j/18
            fold=.5+.5*cos(i*tau/6)
            pinch=sin(v*pi*.84)**2
            u=.56+.603*pinch+i/36*(.948-.52*pinch)
            return (side*u,1.186-v*2.677+v**4*.035*fold,.26+.082*fold+.049*sin(v*pi))
        for i in range(36):
            if i%6==0:
                x,y,z=drape(i,0)
                a.tube((x,y,z),(x,1.223,.248),.016,gold)
            for j in range(18):
                c=tint('9b3453',.68+.29*cos((i+.5)*tau/6))
                q=[drape(i,j),drape(i,j+1),drape(i+1,j+1),drape(i+1,j)]
                a.face(q if side>0 else q[::-1],brass if j==11 or i==0 else c)
        a.strand([drape(2,11),(side*1.047,-.586,.427),(side*1.037,-.848,.429)],.011,gold)
        a.soft(side*1.037,-.906,.429,.069,.18,.061,brass)
    a.ship('drapes')
    a=Kit()
    a.lathe(0,0,[(0,.149,ink),(.028,.149,brass),(.314,.202,oak),(.332,.223,brass),(.38,.224,warm)])
    a.disc(0,.369,0,.195,.018,ink)
    for i in range(12):
        x=rnd(-.358,.36);z=rnd(-.25,.25)
        h=.57 if i==0 else rnd(.095,.331)
        c=jade if i==0 else pick(['b7753b',brass,warm])
        for j in range(10):
            t=j/10
            u=x*t;v=.36+h*sin(t*2.43);w=z*t
            a.leaf(u,v,w,.058,.032,.023,.023,c)
            a.leaf(u,v,w,-.058,.036,.021,.026,c)
            if j:a.tube(last,(u,v,w),.004,oak)
            last=(u,v,w)
    a.ship('fern')
    a=Kit()
    for x,y,w,h,k in [(0,0,1.096,1.362,0),(-1.046,.255,.735,.864,2),(-.973,-.517,.551,.487,1),(.984,.149,.603,.891,1),(.937,-.549,.638,.33,2)]:
        picture(a,x,y,0,w,h,k)
    a.ship('prints')
    a=Kit()
    for i in [-1,1]:
        picture(a,0,i*.409,0,.688,.737,1 if i<0 else 0)
    a.ship('pair')


def trimmings():
    a=Kit()
    a.box(0,0,0,2.882,.397,.079,wood)
    a.frame(0,0,.053,2.864,.388,.034,.016,brass)
    a.box(0,0,.049,2.755,.306,.031,ink)
    for s in [-1,1]:
        a.star(s*1.194,0,.082,.107,gold)
        for u in [-1,1]:a.oval(s*1.19+.116*u,0,.078,.016,.016,brass)
    a.ship('title')
    a=Kit()
    # A Gothic moth panel, mirrored amber and bottle-green panes against dark lead.
    for r,z,c in [(.65,0,ink),(.632,.01,brass),(.594,.026,wood),(.57,.035,ink),(.545,.042,'233853')]:
        a.oval(0,0,z,r,r,c,48,.016)
    for i in range(24):
        v=i*tau/24
        def xy(rad,offset=0):
            return (rad*cos(v+offset),rad*sin(v+offset))
        a.poly([xy(.31),xy(.505,-.114),xy(.529),xy(.505,.114)],.048,teal if i%2 else '395c6f')
        a.oval(*xy(.568),.054,.014,.014,gold,6)
    a.oval(0,.175,.056,.205,.205,gold)
    a.oval(0,.219,.059,.174,.174,ink)
    a.star(0,.246,.064,.078,ivory)
    for s in [-1,1]:
        for v,scale,c in [(.069,1.,ink),(.074,.88,ruby),(.079,.67,rose),(.085,.47,peach)]:
            def wing(pts):
                a.poly([((x*scale+.012)*s,(y+.055)*scale-.047) for x,y in pts],v,c)
            wing([(.0,-.074),(.18,.131),(.45,.195),(.387,-.041),(.21,-.105)])
            wing([(.0,-.09),(.253,-.096),(.275,-.232),(.152,-.327),(.021,-.19)])
        a.oval(.245*s,.007,.093,.061,.055,ink)
        a.oval(.246*s,.011,.095,.034,.029,gold)
        a.strand([(0,0,.089),(.044*s,.086,.089),(.11*s,.117,.09)],.012,brass)
    a.oval(0,-.083,.094,.043,.167,ink)
    a.star(0,-.088,.099,.045,ivory)
    a.ship('moth')
    a=Kit()
    for s in [-1,1]:
        for t in [-1,1]:a.leg(.644*s,.174*t,.44,.046)
    a.soft(0,.417,0,1.456,.101,.495,wood,.23)
    a.soft(0,.526,0,1.438,.158,.513,teal,.39)
    a.ring(0,.539,0,.713,.253,.008,brass)
    for i in range(5):a.box(0,.124,(i-2)*.081,1.3,.037,.065,warm)
    for j in [-1,1]:
        for s in [-1,1]:
            x=j*.31+s*.085
            a.soft(x,.17,0,.137,.041,.308,ivory)
            a.soft(x,.222,0,.143,.113,.29,ruby if j<0 else pine,.73)
            a.soft(x,.276,-.071,.091,.041,.112,ink)
            for i in range(3):a.box(x,.28,i*.028+.002,.083,.008,.009,ivory)
    a.ship('bench')
    a=Kit()
    for x in [-.61,.61]:
        for z in [-.187,.187]:a.leg(x,z,.381,.053)
    a.soft(0,.586,0,1.47,.654,.53,wood,.211)
    a.soft(0,.945,0,1.56,.089,.6,oak,.212)
    a.frame(0,.575,.283,1.391,.576,.037,.024,brass)
    a.box(0,.567,.296,1.291,.475,.029,ink)
    for i in range(32):
        x=-.624+.04*i
        a.box(x,.567,.32,.021,.459,.02,warm)
    a.soft(-.089,1.269,0,.877,.592,.387,warm,.324)
    a.soft(-.089,1.269,.097,.787,.482,.22,ink,.274)
    a.soft(-.089,1.324,.183,.723,.319,.08,brass,.37)
    for i in range(7):
        a.box(-.089,1.204+.039*i,.23,.63,.015,.014,wood)
    for x in [-.368,.186]:
        a.oval(x,1.108,.231,.055,.055,brass,24,.027)
        a.oval(x,1.108,.235,.04,.04,ink)
    a.box(-.09,1.11,.224,.367,.065,.013,gold)
    for j in range(18):a.box(-.259+j*.02,1.113,.234,.005,.014 if j%3 else .031,.011,warm)
    a.box(.016,1.11,.239,.011,.061,.006,ruby)
    for i in range(6):
        a.box(.515,1.011+i*.046,.02,.27,.044,.271,pick([ruby,plum,teal,brass]))
        a.box(.515,1.01+i*.046,.161,.225,.024,.008,ivory)
    a.ship('wireless')
    a=Kit()
    a.lathe(0,0,[(0,.159,wood),(.067,.179,brass),(.418,.235,teal),(.436,.255,brass),(.479,.26,pine)])
    a.disc(0,.459,0,.236,.021,ink)
    for i in range(28):
        t=i*tau/9.33
        h=.73+1.09*i/28
        r=.444-.203*i/28
        x=r*cos(t);z=r*sin(t)
        a.tube((0,.45,0),(x,h,z),.008,pine)
        a.leaf(x,h,z,.135*cos(t),.319,.09*sin(t),.093,pick([teal,jade,'55865f','336253']))
    a.ship('palm')
    a=Kit()
    for i in range(2):
        for sign in [-1,1]:
            a.box(0,sign*(.096+i*.055),.014,.664,.018,.024,brass)
    a.star(0,0,.032,.166,gold)
    for s in [-1,1]:a.star(s*.216,0,.033,.074,brass)
    a.ship('flourish')


if __name__=='__main__':
    trimmings()
    architecture()
    seating()
    tables()
    media()
    entry()
    tree()
    window()
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/hearth.blend'),compress=True)
