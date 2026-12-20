"""Dive gallery additions in metric, Y up. Blender 3.6 -b -P art_pipeline/sounding.py."""
import sys,random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from tides import Shop, band, shell, window, arch, ink, night, slate, lagoon, sea, foam, ice, gold, old, pink, blue, pearl, violet, S
from math import tau,pi,sin,cos

def deck():
    # Origin at the outside ladder landing. All visible wood clears the deck collider by < 1 cm.
    m=Shop()
    length=9.9
    for i in range(45):
        z=-.11-i*.22
        m.box(0,-.012,z,1.48,.034,.211,['834e46','995f4b','b67b56','965440','a76a52'][i%5])
        for side in S:
            m.box(side*.47,.006,z+.06,.26,.002,.009,'e39c67')
            m.box(side*.626,.007,z,.036,.005,.036,old)
    for x in [-.73,.73]:
        m.box(x,-.047,-4.95,.097,.137,length,slate)
        m.box(x,.026,-4.95,.046,.012,length,gold)
        m.box(x-.06,-.092,-4.95,.058,.033,length,old)
        for z in [-.135,-2.4,-4.8,-7.2,-9.76]:
            m.box(x,-.022,z,.113,.144,.13,gold)
    def rail(a,b,n):
        def at(u,y):
            return (a[0]+(b[0]-a[0])*u,y,a[1]+(b[1]-a[1])*u)
        for y,r,c in [(.12,.038,old),(.17,.018,gold),(.92,.026,sea),(1.017,.049,gold)]:
            m.tube(at(0,y),at(1,y),r,c)
        for j in range(n+1):
            m.tube(at(j/n,.01),at(j/n,1.05),.047,lagoon)
            for y,r,col in [(.07,.079,old),(.16,.065,gold),(.92,.061,gold),(1.03,.063,old)]:
                m.tube(at(j/n,y-.035),at(j/n,y+.035),r,col)
            m.dot(*at(j/n,1.11),.069,ice)
        for j in range(n):
            p=lambda u,y:at((u+j)/n,y)
            for s in S:
                m.strand([p(.5,.17),p(.5+.27*s,.53),p(.5,.92)],.021,sea)
                m.tube(p(.5+.39*s,.17),p(.5+.39*s,.92),.014,gold)
            m.strand([p(.5+.13*cos(i*tau/16),.539+.142*sin(i*tau/16)) for i in range(17)],.017,gold)
            m.dot(*p(.5,.54),.047,foam)
    rail((.72,-.04),(.72,-9.86),9)
    rail((-.71,-9.86),(.72,-9.86),2)
    # Leave the full ladder exit unobstructed.
    for s in S:
        for dx in [.43,.57,.72]:
            m.tube((s*dx,0,0),(s*dx,1.03,0),.033,sea)
        for h in [.1,.51,1.02]:
            m.tube((s*.4,h,0),(s*.747,h,0),.035,gold)
        m.dot(s*.43,1.067,0,.065,ice)
    m.ship("landing")

def spring():
    m=Shop()
    m.box(1.42,0,0,2.84,.088,.619,lagoon)
    m.box(1.52,.046,0,2.57,.016,.57,sea)
    for s in S:
        m.box(1.43,.047,s*.286,2.8,.019,.025,gold)
        m.box(1.42,.016,s*.311,2.83,.021,.005,foam)
    for j in range(38):
        x=.32+.056*j
        m.box(x,.056,0,.02,.005,.495,'51c5b6' if j%4 else '90ebd3')
    for i in range(3):
        for s in S:m.tube((2.42+i*.127,.06,s*.194),(2.51+i*.127,.06,0),.012,pearl)
    m.box(2.811,.004,0,.077,.105,.625,gold)
    m.ship('spring')
    m=Shop()
    m.box(0,.01,0,.32,.125,.79,slate)
    for z in [-.34,.34]:
        m.box(0,.026,z,.356,.155,.1,old)
        for x in [-.108,.108]:
            m.tube((x,.095,z),(x,.118,z),.038,gold)
            m.box(x,.12,z,.044,.004,.009,ink)
    for x in [-.11,.11]:
        m.box(x,.082,0,.017,.022,.59,gold)
    for i in range(-4,5): m.box(0,.078,i*.06,.13,.01,.023,sea)
    m.ship('hinge')

def crown():
    m=Shop()
    # Leaded lights, fan vaults and a faceted moon spanning the cliff above the waterline.
    for x in range(-10,11,2):
        m.box(x,11.16,0,1.998,6.13,.12,night)
        for k in range(-3,4):
            m.box(x+.241*k,11.2,.08,.15,5.82,.057,slate if (k+x//2)%2 else lagoon)
        for s in S:
            m.box(x+s*.98,11.3,.14,.06,5.91,.12,old)
            m.box(x+s*.926,11.3,.17,.023,5.88,.06,gold)
        arch(m,x,12.55,.175,.91,1.06,.053,gold)
        arch(m,x,12.55,.188,.81,.96,.021,ice)
        m.star(x,13.06,.208,.27,pearl)
        if abs(x)>2:
            window(m,x,11.57,.198,.81,abs(x//2)%3)
            shell(m,x,9.62,.23,.59)
            for j in range(4):m.dot(x,10.28+j*.115,.234,.025,ice)
    for y,w,c in [(9.16,.23,slate),(9.295,.05,gold),(9.39,.022,foam),(13.86,.12,gold),(14.03,.26,slate)]:
        m.box(0,y,.146,21.72,w,.17,c)
    window(m,0,11.52,.28,2.04,0)
    for s in S:
        for j in range(4):
            m.strand([(s*(1.6+i*.16),10.42+j*.23+.3*sin(i*.45+j*.38),.231) for i in range(21)],.024,gold if j%2 else sea)
        for i in range(3):
            m.star(s*(2.36+i*.36),11.55+i*.515,.22,.153+i*.024,ice)
    m.ship("soundings")

def polyps():
    for k,palette in enumerate([('6f274f','ed5a79','ffa882','ffdfa1'),('344281','347fc1','32d2bb','b7fff0'),('5e337b','a65cd6','ef8ed7','fff1f5')]):
        m=Shop()
        rng=random.Random(845+k)
        # Thin concentric foliose colonies. Curled pale rims and shadowed undersides.
        for j in range(9):
            a=j*2.4
            r=.32-.017*j
            x,z=.26*cos(a),.26*sin(a)
            y=j*.067
            m.tube((0,-.09,0),(x,y,z),r*.32,palette[0])
            def pt(i,b):
                ang=tau*i/24
                rad=b*r*(1+.077*cos(ang*6+j)+.043*sin(ang*3))
                return (x+rad*cos(ang),y+.125*b*b+b*.04*sin(ang*3+a),z+rad*sin(ang))
            for i in range(24):
                m.face([pt(i,0),pt(i,.78),pt(i+1,.78)],palette[1])
                for lo,hi,index in [(.78,.93,2),(.93,1,3)]:
                    m.face([pt(i,lo),pt(i,hi),pt(i+1,hi),pt(i+1,lo)],palette[index])
        m.ship('petal_'+str(k))

deck()
spring()
crown()
polyps()
