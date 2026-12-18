"""Bedroom finishes. Run blender -b --factory-startup -P art_pipeline/satin.py.
Metres, +Y up, +Z forward. Prop pivots match the interactive collision bodies.
"""
from pathlib import Path
from math import sin, cos, sqrt, pi, tau, exp
from random import Random
import sys
sys.path.insert(0, str(Path(__file__).parent))
import hallows
from hallows import Shop, ROOT, tint

hallows.OUT = ROOT / 'assets/models/satin'
hallows.OUT.mkdir(exist_ok=True)
S = (-1, 1)
black, ink, plum, wood = '110d1c','251731','4a2342','622c42'
cherry, rose, pink, shell = '991e47','e04172','ff86ae','ffddd2'
brass, gold, light = '99533b','efac58','ffe6a2'
silver, lilac, violet = 'c5c2d9','be94dc','774481'


def hoop(m,x,y,z,r,w,c,n=32):
    m.strand([(x+r*sin(tau*i/n),y+r*cos(tau*i/n),z) for i in range(n+1)],w,c)


def moon(m,x,y,z,r,c):
    arc = [(cos(.78+4.723*i/24),sin(.78+4.723*i/24)) for i in range(25)]
    inner = [(.50+.733*cos(-1.28-3.723*i/24),.733*sin(-1.28-3.723*i/24)) for i in range(1,24)]
    m.poly([(x+a*r,y+b*r) for a,b in arc+inner],z,c)


def guitar():
    m = Shop()
    # Double-cut, wine sunburst and cream binding. The back is closed for side views.
    edge = [(0,.081),(.104,.048),(.201,.004),(.157,.151),(.172,.19),
            (.227,.252),(.157,.268),(.118,.305),(.123,.367),(.194,.546),
            (.101,.487),(.066,.425),(.031,.412),(0,.414)]
    contour = edge + [(-x,y) for x,y in reversed(edge[1:-1])]
    for i,(scale,c) in enumerate([(1,black),(.984,gold),(.966,ink),(.896,cherry),(.817,'ae2349')]):
        path = [(x*scale,.266+(y-.266)*scale) for x,y in contour]
        m.poly(path,.036+.002*i,c,.078 if i==0 else .002)
        if i==0: m.poly(path,-.042,black)
    for s in S:
        m.poly([(s*x,y) for x,y in [(.042,.101),(.162,.048),(.119,.178),(.183,.235),
                                    (.101,.242),(.095,.341),(.061,.365),(.03,.338)]],.045,ink,.003)
        m.star(.123*s,.132,.046,.034,gold)
        m.star(.11*s,.19,.047,.012,shell)
        m.strand([(.126*s,.419,.044),(.082*s,.354,.044),(.069*s,.292,.044)],.003,pink)
    # Neck, 22 frets and pearl markers.
    m.box(0,.676,.007,.068,.607,.061,wood)
    m.box(0,.674,.04,.066,.612,.009,gold)
    m.box(0,.674,.046,.059,.612,.006,black)
    for j in range(23):
        y = .185+.786*2**(-j/12)
        m.box(0,y,.05,.062,.003 if j else .012,.004,silver)
        if j in [3,5,7,9,12,15,17,19,21]:
            for x in ([-.012,.012] if j==12 else [0]):
                m.star(x,y+(y-.185)*.029,.051,.009 if j<13 else .006,shell)
    head = [(-.032,.961),(-.069,1.113),(-.038,1.092),(0,1.185),(.038,1.092),(.069,1.113),(.032,.961)]
    m.poly(head,.043,ink,.061)
    m.poly(head,-.018,wood)
    m.star(0,1.11,.045,.033,rose)
    for s in S:
        for j in range(3):
            x,y = s*(.024+.005*j),1+j*.035
            m.tube((x,y,.014),(x+s*.034,y,.014),.004,silver)
            m.soft(x+s*.033,y,.014,.017,.024,.014,gold)
            m.oval(x,y,.058,.008,.008,gold,10,.016)
        for j in range(3):
            x = s*(.005+j*.01)
            m.strand([(x,.155,.069),(x*.83,.973,.063),(s*(.034-j*.005),1.07-.035*j,.053)],.0011,silver)
    for y in [.235,.325]:
        m.box(0,y,.051,.103,.048,.013,black)
        for s in S:
            m.box(0,y+s*.01,.059,.089,.015,.006,'51354a')
            for j in range(6): m.oval(.01*j-.025,y+s*.01,.063,.003,.003,light,6)
    for y in [.155,.184]:
        m.box(0,y,.054,.086,.014,.019,gold)
    for x,y in [(.076,.156),(.074,.207),(.136,.222)]:
        m.oval(x,y,.062,.016,.016,gold,12,.018)
        m.oval(x,y,.064,.012,.012,black,12)
        m.box(x+.003,y+.006,.065,.003,.007,.002,light)
    m.ship('night_chord')


def coffee():
    m = Shop()
    m.disc(0,.004,0,.098,.008,ink,40)
    m.ring(0,.008,0,.091,.091,.0017,gold,1)
    for j in range(24):
        a = tau*j/24
        m.disc(.098*sin(a),.004, .098*cos(a),.012,.006,plum,9)
        m.disc(.098*sin(a),.0075,.098*cos(a),.005,.001,pink,8)
    m.lathe(0,0,[(.008,.045,ink),(.016,.049,black),(.02,.049,gold),(.031,.058,ink),
                  (.053,.066,plum),(.096,.069,ink),(.13,.068,ink),(.135,.069,rose),
                  (.141,.069,ink),(.144,.068,gold),(.144,.061,light),(.024,.061,plum)],40)
    m.disc(0,.024,0,.061,.002,ink)
    m.strand([(-.059-.058*sin(i*pi/16),.079+.041*cos(i*pi/16),0) for i in range(17)],.01,plum)
    for y in (.041,.118):
        m.soft(-.064,y,0,.027,.026,.026,gold)
    # Cat face and crescent maker's mark, wrapped toward the desk chair.
    face = Shop()
    for s in S:
        face.poly([(s*x,y) for x,y in [(.014,.14),(.037,.128),(.034,.166)]],.061,ink,.008)
        face.poly([(s*x,y) for x,y in [(.023,.14),(.032,.134),(.031,.157)]],.062,rose)
        face.strand([(s*.022+.012*cos(j*pi/8),.083+.008*sin(j*pi/8),.069-.005*s*cos(j*pi/8)) for j in range(9)],.002,gold)
        for j in range(2):
            face.tube((s*.031,.073-j*.004,.063),(s*.049,.073-j*.008,.05),.0012,pink)
        face.strand([(0,.074,.07),(s*.006,.068,.07),(s*.011,.071,.07)],.0013,shell)
    face.oval(0,.074,.072,.005,.003,rose)
    moon(face,0,.112,.07,.014,gold)
    face.star(.009,.112,.071,.006,light)
    m.place(face,0,0,0,-22)
    m.ship('familiar')
    # Separate insert drops down the straight inside wall on each sip.
    m = Shop()
    m.disc(0,.127,0,.0615,.005,'874024',40)
    m.disc(0,.13,0,.057,.001,'c37442',40)
    m.strand([(.0016*i*cos(i*.51),.131,.0016*i*sin(i*.51)) for i in range(35)],.0021,'ffe0a2')
    for i in range(5):
        block = Shop()
        block.soft(0,0,0,.025,.016,.022,'efbb86',.36,10,6)
        block.box(-.006,.008,0,.004,.001,.014,'ffebd1')
        m.place(block,.038*sin(i*1.32),.134,.038*cos(i*1.32),i*71)
    m.ship('caramel')


def dream():
    m = Shop()
    m.tube((0,.055,0),(0,-.081,0),.004,gold)
    for y in (-.02,-.043,-.066):
        m.dot(0,y,0,.012,rose if y==-.043 else gold)
    cy = -.316
    def point(r,a,z=0):
        return (r*sin(a),cy+r*cos(a),z)
    hoop(m,0,cy,0,.238,.015,plum,48)
    hoop(m,0,cy,0,.218,.004,gold,48)
    for j in range(16):
        a = j*tau/16
        for off in [-.026,.026]:
            m.tube(point(.22,a+off),point(.253,a+off),.009,rose)
        m.dot(*point(.238,a),.018,gold)
        m.dot(*point(.238,a,.011),.012,cherry)
        # Two interlaced webs form a rosette around the moonstone.
        for k,(outer,inner) in enumerate(((.222,.149),(.149,.071))):
            m.strand([point(outer,a-.3927),point(inner,a,.007 if k else -.007),point(outer,a+.3927)],.0022,shell if k else lilac)
        m.dot(*point(.148,a),.007,pink)
    hoop(m,0,cy,0,.07,.006,gold)
    moon(m,0,cy,0,.057,light)
    m.star(.023,cy,0,.024,pink)
    m.ship('lunar_web')
    for i,c in enumerate((rose,violet,pink)):
        m = Shop()
        stem = .052+.027*i
        m.tube((0,0,0),(0,-stem-.043,0),.0035,gold)
        for j,dye in enumerate([gold,c,ink,gold]):
            m.dot(0,-stem+.029-.021*j,0,.016 if j==1 else .011,dye)
        def quill(t):
            return (.034*t*t,-stem-.038-.223*t,.026*sin(pi*t))
        m.strand([quill(j/14) for j in range(15)],.003,light)
        for s in S:
            def vane(j):
                t = j/14
                x,y,z = quill(t)
                w = sin(pi*t)**.66*(.033 if s==1 else .041)
                return (x+w*s,y+sin(pi*t)*.038,z-.012*sin(pi*t))
            for j in range(14):
                if (j+3*s+i)%8==0: continue
                path = [quill(j/14),vane(j),vane(j+1),quill((j+1)/14)]
                m.face(path[1:] if j==0 else path[:-1] if j==13 else path,
                       tint(gold if j in (10,11) else c,.76+.135*s+.09*(j%2)))
        m.ship('plume_%d'%i)


def mirror():
    m = Shop()
    # Leave the moving glass unobstructed. The crown belongs to the wall shell.
    m.frame(0,0,.012,1.01,1.97,.088,.09,wood)
    m.frame(0,0,.056,.94,1.86,.024,.052,ink)
    m.frame(0,0,.068,.858,1.778,.023,.01,gold)
    m.frame(0,0,.068,.893,1.813,.019,.009,brass)
    for s in S:
        x = .481*s
        m.lathe(x,.066,[(-1.05,.046,ink),(-1.025,.049,brass),(-.96,.036,wood),(-.94,.051,gold),
                        (-.864,.045,ink),(-.841,.045,brass),(-.784,.029,wood),(.77,.029,plum),
                        (.83,.045,wood),(.851,.045,gold),(.97,.041,ink),(1,.051,brass),
                        (1.075,.033,wood),(1.092,.017,gold)],12)
        for j in range(17):
            y = -.786+j*.093
            m.leaf(x,y,.098,s*(-1)**j*.038,.104,.004,.015,brass)
            m.dot(x,y,.101,.009,gold)
        for d in S:
            m.box(s*.217,.935*d,.059,.438,.094,.041,plum)
            m.box(s*.216,.978*d,.086,.431,.009,.011,gold)
            for j in range(4):
                m.star(s*(.114+.077*j),.935*d,.089,.022 if j%2 else .012,light)
            for i in range(7):
                a = i*tau/7
                m.soft(x+.031*sin(a),d*.926+.031*cos(a),.111,.056,.054,.045,cherry,.89,8,5)
            m.soft(x,d*.926,.129,.07,.07,.048,rose,.78,9,6)
            m.star(x,d*.926,.156,.026,light)
        m.leaf(0,.935,.097,.104*s,.032,.005,.03,gold)
        m.leaf(0,-.935,.097,.104*s,-.032,.005,.03,gold)
    for d in S:
        m.oval(0,d*.935,.105,.044,.061,gold,8,.025)
        m.oval(0,d*.935,.111,.032,.048,cherry,8)
        m.star(0,d*.935,.112,.027,pink)
    m.ship('briar_glass')


def grid(m,point,n,k,color):
    for i in range(n):
        for j in range(k):
            m.face([point(a/n,b/k) for a,b in [(i,j),(i,j+1),(i+1,j+1),(i+1,j)]],
                   color(i,j) if callable(color) else color)


def laundry():
    # Pattern pieces follow curved centre lines. Keep the printed details on the folds.
    def cloth(m,path,width,pattern,base,length=24,print_panel=False):
        def point(u,v):
            x,z = path(v)
            a,b = path(v+.001)
            r = width(v)*(2*u-1)
            q = r/sqrt((a-x)**2+(b-z)**2)
            h = .021 + .009*sin(14*u+9*v)+.007*sin(31*u-11*v)+.005*cos(26*v-7*u)
            height = base + max(.005,h)*(.36+.75*sin(pi*u))
            if print_panel:
                # The stiff screen print holds the centre flatter than the hem.
                weight = min(1., max(0., .57-abs(.5-u))*5, max(0., .33-abs(v-.39))*8)
                height += weight*(.055+.006*u-height)
            return (x+q*(b-z),height,z-q*(a-x))
        grid(m,point,20,length,pattern)
        for edge in [lambda v:point(0,v),lambda v:point(1,v),lambda u:point(u,0),lambda u:point(u,1)]:
            def rim(u,v):
                x,y,z = edge(u)
                return x,y*(1-v)+.002*v,z
            grid(m,rim,length,1,tint(pattern(0,0),.64))
        return point
    m = Shop()
    for s in S:
        cloth(m,lambda v:(s*(.091+.155*v),-.161+.08*v),lambda v:.086-.02*v,
              lambda i,j:cherry if j in (20,22) else ink,.015)
    p = cloth(m,lambda v:(.022*sin(v*5),-.199+.421*v),lambda v:.161+.009*cos(v*6.1),
              lambda i,j:plum if j==22 else ink,.023,print_panel=True)
    m.ring(0,.061,-.188,.065,.036,.01,plum,.88)
    m.disc(0,.06,-.188,.036,.008,black)
    def print_at(u,v,h=.002):
        x,y,z = p(u,v)
        return (x,y+h,z)
    # Hand-printed winged skull.
    for s in S:
        pts = [(.48,.36),(.25,.245),(.123,.279),(.204,.372),(.168,.42),(.311,.412),(.264,.487),(.485,.461)]
        m.face([print_at(.5+s*(.5-u),v,.002) for u,v in pts],rose)
    for j,(u,v,w,h,c) in enumerate([(.5,.39,.15,.115,shell),(.5,.49,.09,.054,shell),
                                     (.431,.412,.046,.036,black),(.569,.412,.046,.036,black)]):
        m.face([print_at(u+w*cos(i*pi/10),v+h*sin(i*pi/10),.003+j*.001) for i in range(20)],c)
    for dx in [-.036,0,.036]:
        m.tube(print_at(.5+dx,.51,.009),print_at(.5+dx,.543,.009),.002,ink)
    for j in range(3):
        m.strand([print_at(.31+.04*j+.038*i,.596+.046*j+.022*cos(.66*i),.004) for i in range(11-2*j)],.005,rose if j!=1 else shell)
    m.ship('band_tee')
    m = Shop()
    def tartan(i,j):
        return ('39192f','74213c','9b3351','491e37','33162c','591631')[(i%10//3+j%12//5)%6] if i%10!=4 and j%12!=4 else 'bd6082'
    for s in S:
        def path(v):
            return (s*(.071+.047*v)+.028*sin(5*v+s),-.134+.422*v-.039*v*(s+1))
        p = cloth(m,path,lambda v:.077-.018*v,tartan,.023,36)
        m.strand([p(.11,j/24) for j in range(25)],.0025,'c68877')
        grid(m,lambda u,v:(lambda x,y,z:(x,y+.005,z))(*p(u,.909+.09*v)),18,4,'49263f')
    p = cloth(m,lambda v:(0,-.209+.155*v),lambda v:.136+.044*v,tartan,.039,13)
    m.strand([p(i/16,.081) for i in range(17)],.012,ink)
    for s in S:
        m.strand([p(.5+s*(.19+.21*v/10),.3+.35*sin(v*pi/20)) for v in range(11)],.004,gold)
        m.tube(p(.5+.28*s,0),p(.5+.28*s,.28),.006,rose)
    m.dot(*p(.5,.123),.012,gold)
    m.ship('plaid')
    m = Shop()
    for s in S:
        def path(v):
            return (s*(.081+.014*sin(9*v+s)+.108*max(0,(v-.68)/.32)**1.6),-.216+.398*v+.018*s)
        cloth(m,path,lambda v:(.05+.009*cos(8*v))*sqrt(max(.008,1-v**15)),lambda i,j:plum if j<3 or j>27 else
              (rose if s>0 else lilac) if j%6<3 else black,.017,32)
    m.ship('stockings')



def four_poster():
    m = Shop()
    # Underside and turned posts. Nothing between the legs below y=.38.
    m.box(0,.427,0,1.62,.092,2.08,ink)
    for i in range(11):
        m.box(0,.39,-.94+i*.188,1.55,.019,.16,wood)
    for s in S:
        for z in [-1.06,1.06]:
            x = .82*s
            top = 1.54 if z<0 else .73
            m.lathe(x,z,[(0,.062,black),(.038,.068,wood),(.053,.054,gold),(.224,.038,plum),
                         (.26,.057,brass),(.305,.069,wood),(.348,.048,ink),(.377,.06,brass),
                         (.41,.074,ink),(top-.117,.058,ink),(top-.107,.066,gold),
                         (top-.046,.055,wood),(top-.023,.076,brass),(top,.077,gold)],12)
            if z<0:
                m.pumpkin(x,top,z,.106)
            else:
                m.soft(x,top+.046,z,.135,.124,.135,wood,.72)
                m.star(x,top+.052,z+.069,.045,gold)
                m.dot(x,top+.12,z,.024,gold)
        m.box(.797*s,.471,0,.085,.18,2.102,wood)
        m.box(.836*s,.405,0,.014,.017,2.101,gold)
    m.box(0,.518,1.068,1.584,.274,.086,wood)
    m.frame(0,.505,1.118,1.534,.191,.02,.014,brass)
    m.box(0,.508,1.124,1.485,.14,.018,plum)
    for i in range(-5,6):
        m.star(.135*i,.497,1.137,.033 if i%2 else .021,gold)
    # Stepped, upholstered headboard with pierced bat silhouette and a harvest moon.
    profile = [(-.82,.398),(-.82,1.431),(-.69,1.402),(-.56,1.429),(-.44,1.544),
               (-.26,1.58),(0,1.696),(.26,1.58),(.44,1.544),(.56,1.429),
               (.69,1.402),(.82,1.431),(.82,.398)]
    for j,(dye,scale) in enumerate([(ink,1),(brass,.967),(wood,.945),(gold,.882),(plum,.864),('852749',.822)]):
        m.poly([(x*scale,1.05+(y-1.05)*scale) for x,y in profile],-1.041+.009*j,dye,.105 if not j else .01)
    m.oval(0,1.382,-.982,.142,.142,'f78038',32)
    m.oval(0,1.382,-.979,.123,.123,light,32)
    m.bat(0,1.371,-.963,.313,black)
    for s in S:
        for j in range(4):
            m.star((.351+.087*j)*s,1.327+.067*cos(j*1.4),-.98,.04 if j%2==0 else .019,gold)
        for j in range(10):
            a,b = profile[1+j//2],profile[2+j//2]
            m.dot(s*abs(a[0]+(b[0]-a[0])*(j%2)*.5)*.914,1.05+(a[1]-1.05+(b[1]-a[1])*(j%2)*.5)*.914,-1.003,.011,light)
    m.soft(0,.636,0,1.654,.286,2.082,'b44c69',.24,40,16)
    m.ring(0,.695,0,.826,1.042,.009,gold,.24)
    m.ship('all_hallows')


def emblem(k):
    a = Shop()
    if k==0:
        a.bat(0,0,0,.119,black)
    elif k==1:
        moon(a,-.016,0,0,.084,light)
        a.star(.043,0,.002,.028,pink)
        a.star(.076,.049,.002,.012,shell)
    elif k==2:
        for s in [-1,1,0]:
            a.oval(.044*s,-.008,abs(s)*-.001,.051,.071,'ee6b29' if s else 'ff912f',12)
        a.poly([(-.012,.05),(.003,.092),(.025,.088),(.009,.051)],.002,brass)
        for s in S:
            a.poly([(.017*s,0),(.063*s,.001),(.043*s,.036)],.002,black)
        a.poly([(-.054,-.018),(-.019,-.028),(0,-.018),(.029,-.026),(.056,-.015),(.026,-.046),(-.032,-.047)],.003,black)
    else:
        a.poly([(.066*cos(i*pi/12),.014+.074*sin(i*pi/12)) for i in range(13)] +
               [(-.078,-.078),(-.039,-.053),(0,-.081),(.026,-.06),(.071,-.078)],0,shell)
        for s in S:
            a.oval(.026*s,.021,.001,.009,.017,ink,8)
            a.oval(.045*s,-.001,.001,.011,.006,rose,8)
        a.oval(0,-.008,.001,.01,.012,black,8)
    return a


def quilt():
    m = Shop()
    # Coordinates are distances along the cover. Roll the last part down over
    # the mattress, keeping the stitched borders parallel to the scalloped hem.
    def wrap(q,edge):
        if q<=edge: return q,0.
        a = min(pi/2,(q-edge)/.105)
        return edge+.105*sin(a), .105*(1-cos(a))+max(0,q-edge-.105*pi/2)
    def surface(u,v,h=0):
        x,a = wrap(abs(u),.747)
        z,b = wrap(v,.954)
        fl = sin(26*v+u*3)+.57*sin(39*v-6*u)
        ft = cos(22*u+v*3)+.4*cos(47*u)
        x += a*(.095*fl-.5*b)
        z += b*(.085*ft-.35*a)
        y = .826+.0025*(fl+ft)-max(a,b)-.13*min(a,b)
        return ((x+h*min(1,a*14))*(1 if u>=0 else -1),y+h*max(0,1-max(a,b)*11),z+h*min(1,b*14))
    dyes = [plum,'9b254d','502355','c14257','35203e','924063']
    for i in range(8):
        for j in range(6):
            x,z = (i-3.5)*.29,-.24+j*.29
            c = dyes[(i+3*j+(i//2)*2)%6]
            def patch(u,v):
                return surface(x+(u-.5)*.29,z+(v-.5)*.29,.005*sin(pi*u)*sin(pi*v))
            grid(m,patch,8,8,lambda u,v:tint(c,.89 if min(u,v,7-u,7-v)==0 else 1.))
            for k in range(7):
                for dim in S:
                    def stitch(t):
                        return surface(x-.14+(t if dim>0 else 0),z-.14+(t if dim<0 else 0),.003)
                    m.tube(stitch(.041*k),stitch(.041*k+.021),.0018,'e89883',4)
            if 0<i<7 and 0<j<5:
                kind = (i+j*3)%4
                e = emblem(kind)
                for face,c in zip(e.faces,e.colors):
                    points = [e.verts[f] for f in face]
                    m.face([surface(x+u,z-w,.014-v) for u,v,w in points],c)
    for s in S:
        for d,c in [(1.153,ink),(1.126,gold),(1.092,rose)]:
            m.strand([surface(s*d,-.385+1.74*i/80,.005) for i in range(81)],.009 if c==ink else .005,c)
    for z,c in [(1.349,ink),(1.322,gold),(1.283,rose)]:
        m.strand([surface(-1.16+2.32*i/96,z,.005) for i in range(97)],.009 if c==ink else .005,c)
    # The folded cuff has a plump, rounded lip, continuous over both sides.
    def cuff(u,v):
        x = (u-.5)*2.32
        return surface(x,-.456+.192*v+.019*cos(9*x)+.014*x,.026+.029*sin(pi*v)**.55)
    grid(m,cuff,88,12,lambda i,j:[ink,rose,plum,plum,plum,cherry,cherry,plum,plum,gold,plum,ink][j])
    for v in [0,1]:
        m.strand([cuff(i/88,v) for i in range(89)],.012,rose)
    # Retain the little controller at the foot of the bed.
    pad = Shop()
    pad.soft(0,0,0,.24,.055,.122,black,.5)
    for s in S:
        pad.soft(.086*s,-.003,.033,.078,.061,.14,ink,.66)
        pad.disc(s*.034,.031,.018,.019,.015,plum)
        pad.disc(s*.034,.041,.018,.014,.007,black)
    for i in range(4):
        pad.disc(.077+.019*cos(i*pi/2),.031,-.012+.019*sin(i*pi/2),.008,.009,[rose,gold,lilac,'74d7bf'][i],8)
    for w,d in [(.046,.013),(.013,.046)]:
        pad.box(-.075,.031,-.014,w,.009,d,lilac)
    m.place(pad,.213,.866,.647,-17)
    m.ship('harvest_quilt')


def pillows():
    m = Shop()
    for j,(x,y,z,w,h,d,c,trim,angle) in enumerate([
            (-.367,.985,-.767,.716,.467,.298,'bd3165',pink,8),
            (.357,.98,-.767,.691,.456,.294,ink,lilac,-6),
            (.042,.953,-.514,.448,.354,.236,'70305b',gold,-12)]):
        a = Shop()
        def fabric(u,v,s=1):
            t,r = u*2-1,v*2-1
            loft = (max(0,1-t*t)*max(0,1-r*r))**.43
            pleats = .126*cos(t*15+r*4)*r**4+.11*sin(r*13-t*4)*t**4
            dent = .45*exp(-14*(t*t+r*r)) if j<2 else 0
            return (.5*w*t*(.916+.084*r*r),.5*h*r*(.913+.087*t*t),
                    s*d*.5*(.052+loft*(1+pleats-dent))-.092*r)
        for s in S:
            grid(a,lambda u,v:fabric(u,v,s),24,18,lambda i,k:tint(c,.87+.105*((i//4+k//3)%2)) if j<2 else c)
        for fn in [lambda t:(t,0),lambda t:(t,1),lambda t:(0,t),lambda t:(1,t)]:
            a.strand([fabric(*fn(k/24)) for k in range(25)],.011,trim)
            for k in range(16):
                a.tube(*[fabric(*[.054+.892*b for b in fn((k+q)/16)]) for q in [.06,.56]],.0025,trim)
        if j<2:
            a.oval(0,0,.104,.028,.028,trim,16,.021)
            a.oval(0,0,.108,.019,.019,plum,16)
            for s in S:a.tube((-.008,.008*s,.11),(.008,-.008*s,.11),.0025,gold)
        else:
            for s in S:
                a.star(.125*s,.052,.117,.023,light)
            moon(a,-.016,.014,.13,.071,light)
            a.star(.034,.019,.13,.028,pink)
        m.place(a,x,y,z,angle)
    m.ship('velvet')


def friend(bunny):
    m = Shop()
    fur = 'fa9dbb' if bunny else '443053'
    belly = 'ffdfce' if bunny else '9c668d'
    trim = cherry if bunny else 'f77339'
    ear = 'e4517b' if bunny else 'd68099'
    thread = plum if bunny else shell
    m.soft(0,.121,0,.229,.26,.216,fur,.83,22,14)
    m.soft(0,.102,.076,.164,.159,.079,belly,.9)
    for s in S:
        m.soft(.126*s,.14,.033,.082,.157,.105,fur,.93)
        m.soft(.091*s,.061,.094,.129,.136,.155,fur,.84)
        m.soft(.091*s,.053,.168,.063,.051,.017,ear,.82,10,6)
        for j in [-1,0,1]:
            m.dot(.091*s+.023*j,.092-.008*abs(j),.167-.004*abs(j),.011,belly)
        m.strand([(.126*s+.039*cos(j*pi/10),.142+.007*sin(j*.67),.033+.051*sin(j*pi/10)) for j in range(11)],.002,ear)
    if bunny:
        m.soft(0,.096,-.115,.137,.126,.118,shell,.87)
        # Tall padded ear with a turned-over tip on the right.
        for s in S:
            for i in range(2):
                def ear_point(u,v):
                    a = tau*u
                    bend = max(0,(v-.55)/.45)**1.4 if s>0 else 0.
                    w = (.05 if not i else .027)*(.55+.45*sin(pi*v))*sqrt(max(.0001,1-v**10))
                    return (s*(.064+.049*v+.058*bend)+w*cos(a),
                            .385+.211*v-.146*bend+w*.45*sin(a)*bend,.016+.096*bend+w*.6*sin(a)+i*.023)
                grid(m,ear_point,14,20,ear if i else fur)
    else:
        m.strand([(-.073,.08,-.065),(-.183,.052,-.096),(-.222,.1,-.106),
                  (-.227,.147,-.112),(-.195,.18,-.111)],.023,fur)
        m.dot(-.198,.18,-.111,.031,trim)
        for s in S:
            m.poly([(s*.036,.381),(s*.159,.489),(s*.15,.326)],.063,fur,.109)
            m.poly([(s*.079,.393),(s*.143,.461),(s*.133,.365)],.065,ear)
            m.lathe(.051*s,0,[(.399,.03,black),(.433,.029,brass),(.439,.027,gold),(.459,.021,ink),
                              (.465,.019,gold),(.505,.001,black)],10)
    m.soft(0,.313,.018,.353,.284,.267,fur,.78,32,20)
    for s in S:
        x = .068*s
        m.oval(x,.316,.155,.044,.048,thread,24,.028)
        m.oval(x,.316,.157,.036,.04,black,24)
        if s==(-1 if bunny else 1):
            for d in S:
                m.tube((x-.018,.316+d*.018,.162),(x+.018,.316-d*.018,.162),.005,pink)
            for j in range(8):
                a=j*tau/8
                m.dot(x+.04*cos(a),.316+.043*sin(a),.156,.003,gold)
        else:
            m.oval(x-.012,.331,.16,.012,.013,shell,10)
            m.oval(x+.013,.303,.16,.006,.006,gold,9)
        m.soft(.106*s,.269,.128,.048,.022,.018,ear,.75,10,6)
        if not bunny:
            for i in [-1,1]:
                m.tube((s*.101,.274+i*.006,.135),(s*.173,.268+i*.021,.104),.0026,shell)
        m.strand([(0,.283,.154),(.011*s,.272,.151),(.023*s,.275,.151),(.03*s,.282,.15)],.0028,black)
    m.soft(0,.29,.151,.031,.019,.015,trim,.72)
    for i in range(6):
        y = .375+.012*i
        z = .018+.1335*(1-((y-.313)/.142)**(2/.78))**(.78/2)
        m.tube((-.005,y,z+.002),(.005,y+.003,z+.001),.0019,thread,5)
    # Spiked collar, ribbon and bell.
    m.disc(0,.198,0,.119,.04,ink)
    for j in range(-4,5):
        a = j*.384
        x,z = .119*sin(a),.119*cos(a)
        if bunny:
            m.lathe(x,z,[(.18,.011,brass),(.19,.012,silver),(.219,.001,shell)],7)
        else:
            m.dot(x,.197,z,.009,gold)
    for s in S:
        m.soft(.038*s,.185,.13,.075,.052,.038,trim,.55)
        m.leaf(.008*s,.178,.136,.044*s,-.057,-.002,.016,trim)
    m.dot(0,.181,.149,.024,gold)
    m.star(0,.18,.174,.014,light)
    if bunny:
        for s in S:m.soft(-.096+.032*s,.43,.095,.061,.053,.041,black,.57)
        m.dot(-.096,.431,.115,.021,rose)
    else:
        moon(m,0,.394,.144,.027,gold)
    m.ship('bramble' if bunny else 'cinder')


if __name__ == '__main__':
    guitar()
    coffee()
    dream()
    mirror()
    laundry()
    four_poster()
    quilt()
    pillows()
    friend(True)
    friend(False)
