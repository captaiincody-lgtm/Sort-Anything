"""The Tide Gallery. Run in Blender 3.6 with -b --factory-startup -P art_pipeline/tides.py."""
import sys
from math import tau,pi,sin,cos
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import hallows as kit
from hallows import Shop,ROOT
kit.OUT=ROOT/'assets/models/tides'
kit.OUT.mkdir(exist_ok=True)
ink='101731'
night='182946'
slate='214361'
lagoon='146174'
sea='248d99'
foam='5ce4da'
ice='bcffff'
gold='edb564'
old='9e663f'
pearl='ffedba'
pink='ff9d96'
violet='7564af'
blue='397faa'
S=(-1,1)

def shell(m,x,y,z,r):
    for i in range(-4,5):
        a=i*.275
        h=r*(1-.13*(i/4)**2)
        m.leaf(x,y,z,h*sin(a),h*cos(a),.019,.15*r,pearl if i%2==0 else gold)
    m.oval(x,y,z+.026,r*.245,r*.165,gold,10)
    m.dot(x,y+.081*r,z+.049,.112*r,ice)

def arch(m,x,y,z,w,h,r,c):
    m.strand([(x+w*cos(pi*i/24),y+h*sin(pi*i/24),z) for i in range(25)],r,c)

def band(m,x,y,z,r,w,c,n=40):
    def pt(j,d):return (x+d*cos(tau*j/n),y+d*sin(tau*j/n),z)
    for j in range(n):m.face([pt(j,r),pt(j+1,r),pt(j+1,r-w),pt(j,r-w)],c)

def window(m,x,y,z,r,kind):
    m.oval(x,y,z,r,r,ink,40,.06)
    for j in range(24):
        a=tau*j/24
        def pt(t,d):return (x+r*d*sin(t),y+r*d*cos(t),z+.012)
        b=a+pi/12
        m.face([pt(a,.64),pt(a,.935),pt(b,.935),pt(b,.64)], [blue,violet,sea,lagoon][j%4])
        m.tube(pt(a,.64),pt(a,.96),.014,night)
        if not j%3:m.dot(*pt(a,.83),.036,pearl)
    for d,c in [(1,gold),(.937,old),(.677,gold)]:band(m,x,y,z+.027,r*d,.036,c)
    m.oval(x,y,z+.01,r*.65,r*.65,lagoon,32)
    for k in range(7):
        t=k*2.39
        m.star(x+r*.52*sin(t),y+r*.52*cos(t),z+.04,r*(.032+.04*(k%2)),ice)
    if kind==0:
        # Manta and its long curling tail.
        for s in S:
            m.poly([(x+s*r*u,y+r*v) for u,v in [(0,.17),(.1,.255),(.091,.136),(.28,.156),(.59,.31),(.44,.02),(.26,-.063),(.055,-.23),(0,-.23)]],z+.05,ice if s>0 else foam)
            m.dot(x+.075*r*s,y+.061*r,z+.058,.03,ink)
        m.strand([(x+r*.065*sin(j*.67),y-r*(.17+j*.04),z+.05) for j in range(12)],.016,foam)
    elif kind==1:
        for j in range(-2,3):
            m.strand([(x+r*(j*.123+.05*sin(i*.7+j)),y-r*(.02+i*.044),z+.04) for i in range(11-abs(j))],.016,foam)
        m.poly([(x+r*.39*cos(i*pi/18),y+r*(.35*sin(i*pi/18)+.018)) for i in range(19)],z+.066,pink)
        for j in range(-2,3):m.oval(x+r*.15*j,y,z+.067,.079*r,.061*r,pearl,10)
    else:
        for j in range(5):
            a=j*tau/5
            m.leaf(x,y,z+.055,r*.543*sin(a),r*.543*cos(a),.006,.118*r,pink)
        m.dot(x,y,z+.081,.089*r,pearl)

def bay():
    m=Shop()
    # A full window bay spans one exhibit. Corners clear the entry-mirror axis.
    m.box(0,5.29,0,2.55,10.57,.085,night)
    m.box(0,3.05,.06,2.43,5.34,.06,slate)
    for h,d,c in [(.16,.29,ink),(.33,.055,old),(2.86,.095,old),(2.95,.044,gold),(6.19,.15,ink),(6.31,.061,gold),(9.78,.15,old),(9.9,.052,gold),(10.36,.24,slate)]:
        m.box(0,h,.104,2.55,d,.16,c)
    for s in S:
        x=s*1.197
        m.box(x,5.27,.164,.148,10.58,.204,ink)
        m.box(x,4.94,.274,.067,9.76,.048,lagoon)
        m.box(x,4.94,.302,.021,9.76,.02,gold)
        for y in [.44,2.94,4.91,6.28,8.52,9.89]:
            m.box(x,y,.219,.154,.1,.27,gold)
            m.box(x,y-.105,.18,.144,.094,.25,old)
        m.box(s*1.014,3.934,.149,.033,1.92,.037,sea)
        for i in range(5):
            m.leaf(s*.795,3.03+i*.22,.135,(-1)**i*.157,.432,.012,.087,lagoon if i%2==0 else sea)
    for w,h,c,r in [(1.175,1.1,old,.052),(1.12,1,gold,.032),(1.014,.90,sea,.018)]:
        arch(m,0,4.91,.151,w,h,r,c)
    for j in range(9):
        a=(j+1)*pi/10
        m.dot(.889*cos(a),4.91+.746*sin(a),.167,.035,ice)
    shell(m,0,3.88,.133,.57)
    m.star(0,4.82,.134,.186,foam)
    for i in range(-3,4):
        m.box(i*.307,7.72,.094,.115,2.76,.047,lagoon)
    arch(m,0,8.52,.15,1.157,1.047,.059,old)
    m.ship("bay")
    for k in range(3):
        m=Shop()
        window(m,0,0,.0,1.06,k)
        m.ship("port"+str(k))

def stand():
    m=Shop()
    for y,h,w,d,c in [(.083,.146,1.99,.976,ink),(.164,.045,1.96,.936,old),(.209,.044,1.92,.923,gold),(.518,.582,1.877,.88,night),(.806,.067,1.98,.944,old),(.854,.039,2.02,.969,gold),(.901,.057,1.974,.947,ink),(.929,.023,1.867,.868,foam),(2.058,.037,1.87,.872,foam),(2.113,.09,1.942,.921,night),(2.172,.029,2,.958,gold),(2.223,.084,1.946,.909,slate)]:
        m.box(0,y,0,w,h,d,c)
    m.frame(0,.501,.448,1.806,.521,.044,.023,lagoon)
    for s in S:
        for t in S:
            x=s*.919
            m.tube((x,.91,t*.418),(x,2.117,t*.418),.041,old,8)
            m.tube((x,.965,t*.418),(x,2.02,t*.418),.028,gold,8)
            for y in [1.,1.98]:
                m.box(x,y,t*.418,.084,.036,.09,pearl)
            m.box(s*.939,.517,t*.388,.084,.635,.128,lagoon)
            m.box(s*.956,.517,t*.388,.063,.51,.033,gold)
        for j in range(6):
            m.leaf(s*.832,.274,.477,-s*(j+1)*.086,.452-j*.049,.017,.041,sea if j%2 else gold)
        m.dot(s*.789,.321,.501,.04,ice)
        for y,t in [(1.99,-1),(.993,1)]:
            m.poly([(s*.93,y-t*.04),(s*.93,y+t*.177),(s*.899,y+t*.146),(s*.864,y+t*.066),(s*.748,y-t*.012)],.446,gold,.034)
        m.strand([(s*.102,2.39,.324),(s*.58,2.276,.324),(s*.796,2.294,.324),(s*.865,2.354,.324)],.022,gold)
        m.dot(s*.865,2.354,.324,.055,ice)
    m.oval(0,.507,.486,.261,.232,old,24,.052)
    m.oval(0,.507,.497,.228,.20,lagoon,24)
    shell(m,0,.387,.507,.268)
    for w,h,d,c in [(1.39,.338,.471,old),(1.345,.307,.492,gold),(1.298,.269,.513,ink)]:
        m.box(0,2.322,d,w,h,.055,c)
    for s in S:m.star(.59*s,2.318,.547,.052,pearl)
    m.ship("exhibit")

def ladder():
    m=Shop()
    for s in S:
        x=s*.30
        m.tube((x,0,0),(x,8.92,0),.043,old,10)
        m.tube((x,0,.036),(x,8.92,.036),.013,gold)
        m.strand([(x,8.92+.173*sin(j*pi/12),-.173+.173*cos(j*pi/12)) for j in range(13)]+[(x,8.26,-.346)],.04,gold)
        for j in range(10):
            h=.12+j*.948
            m.tube((x,h,0),(x,h+.081,0),.058,lagoon,8)
            m.tube((x,h+.081,0),(x,h+.108,0),.061,gold,8)
    for j in range(1,28):
        y=j*.30
        m.box(0,y,0,.602,.046,.095,old)
        m.box(0,y,.053,.423,.025,.022,foam if j%3==0 else gold)
        for s in S:m.box(s*.25,y,0,.036,.059,.107,lagoon)
    m.ship("ladder")
    m=Shop()
    m.box(0,0,0,.972,.442,.065,ink)
    m.frame(0,0,.037,.972,.442,.035,.033,gold)
    for s in S:
        m.star(s*.406,0,.044,.046,foam)
        m.box(.246*s,-.31,-.025,.043,.211,.05,old)
    m.ship("sign")

def vault():
    m=Shop()
    # The long arch spans the gallery, with two inset fillets.
    for w,h,r,c in [(10.73,2.06,.147,ink),(10.59,2.024,.061,gold),(10.43,1.917,.079,lagoon)]:
        arch(m,0,8.449,0,w,h,r,c)
    for j in range(25):
        t=j*pi/24
        m.dot(10.43*cos(t),8.407+1.917*sin(t),0,.067,pearl)
    m.ship("rib")
    m=Shop()
    # Nautilus skylight. Horizontal panes divided by a pinwheel of leaded glass.
    for i in range(24):
        a=i*tau/24
        def pt(u,v):return (u*cos(v),0,u*sin(v))
        for j,(lo,hi) in enumerate([(.0,.424),(.424,1.29),(1.29,1.515)]):
            b=a+pi/12
            fan=[pt(hi,a+.09*j),pt(hi,b+.09*j),pt(lo,b+.09*(j-1))]
            if lo>0:fan.append(pt(lo,a+.09*(j-1)))
            m.face(fan,[pearl,[foam,blue,sea,ice][i%4],[blue,violet][i%2]][j])
            m.tube(fan[1],fan[2],.023,slate)
        if i%3==0:m.dot(*pt(1.401,a+.04),.044,pearl)
    for r,c in [(.424,gold),(1.295,night),(1.534,gold),(1.59,old)]:
        m.ring(0,-.013,0,r,r,.037,c,1)
    m.ship("rose")
    m=Shop()
    # Frosted bell and curling glass tentacles.
    m.tube((0,0,0),(0,-1.54,0),.024,gold)
    for y,r,c in [(-.43,.063,sea),(-.87,.084,foam),(-1.35,.13,gold)]:m.dot(0,y,0,r,c)
    m.lathe(0,0,[(-1.948,.504,gold),(-1.898,.482,foam),(-1.74,.427,blue),(-1.58,.328,sea),(-1.465,.132,gold),(-1.432,.012,ice)],20)
    for i in range(12):
        a=i*tau/12
        m.strand([(r*cos(a),y,r*sin(a)) for r,y in [(.515,-1.95),(.443,-1.74),(.339,-1.58),(.13,-1.458)]],.014,gold)
        m.dot(.438*cos(a),-1.962,.438*sin(a),.073,ice)
        if i%2:continue
        strand=[(.33*cos(a+j*.165)+.099*sin(j*.585+a),-1.98-j*.116,.33*sin(a+j*.165)) for j in range(9+i%5)]
        m.strand(strand,.017,foam if i%3 else pink)
        m.dot(*strand[-1],.046,pearl)
    m.dot(0,-1.978,0,.248,pearl)
    m.ship("jelly")

def arcade():
    m=Shop()
    for i in range(5):
        x=(i-2)*3.8
        for s in S:
            m.box(x+.061*s,4.046,-.012,.027,8.09,.03,gold)
            for y,d in [(.278,1),(7.98,-1)]:
                m.leaf(x+s*.071,y,.006,s*.055,d*.792,.037,.069,old)
                m.leaf(x+s*.071,y,.012,s*.311,d*.411,.021,.067,gold)
                m.leaf(x+s*.071,y,.019,s*.513,d*.132,.018,.047,sea)
        for y in [1.33,4.02,6.92]:
            m.oval(x,y,.018,.096,.161,gold,8)
            m.oval(x,y,.029,.066,.112,lagoon,8)
            m.star(x,y,.033,.059,ice)
    for i in range(4):
        x=(i-1.5)*3.8
        for r,y,h,c in [(.038,7.47,.63,old),(.017,7.386,.644,gold)]:
            arch(m,x,y,.032,1.894,h,r,c)
        for j in range(13):
            a=pi*j/12
            m.dot(x+1.886*cos(a),7.438+.612*sin(a),.051,.032,pearl)
    for y,h,c in [(.107,.22,night),(.234,.037,gold),(8.134,.082,slate),(8.195,.033,gold)]:
        m.box(0,y,0,15.51,h,.156,c)
    # A shallow fan crest stays on the front edge, away from the diving boards.
    for s in S:
        for i in range(5):
            m.leaf(0,8.22,.074,s*(1.42+i*.631),1.34-.296*i,.081,.194,[sea,old,lagoon,gold,slate][i])
        m.strand([(s*(1.+i*.232),8.542+.305*cos(i*.405)+.028*i,.076) for i in range(29)],.027,gold)
    window(m,0,9.173,.122,.944,0)
    m.ship("arcade")
    m=Shop()
    # The southern wall has independent upper and lower trim so the cave stays open.
    for y,h,c in [(4.014,.106,old),(4.132,.036,gold),(8.33,.134,ink),(8.46,.041,sea),(10.21,.1,gold)]:
        m.box(0,y,0,21.72,h,.16,c)
    for i in range(-3,4):
        x=i*3.02
        arch(m,x,7.209,.152,1.45,.961,.05,gold)
        for s in S:
            m.box(x+s*1.45,5.68,.131,.114,3.16,.147,slate)
            m.box(x+s*1.45,5.68,.22,.02,3.16,.013,old)
        for j in range(-4,5):
            height=.88-.137*abs(j)
            m.box(x+.27*j,4.21+height*.5,.11,.091,height,.1,lagoon)
        window(m,x,6.482,.135,1.167,(i+3)%3)
        m.star(x,9.266,.144,.384,gold)
    for a,b in [(-10.84,-6.39),(-1.51,-1.196),(1.196,10.84)]:
        for y,h,c in [(.158,.244,ink),(.307,.062,gold),(1.295,.11,old),(1.4,.041,gold),(3.84,.059,lagoon)]:
            m.box((a+b)/2,y,.094,b-a,h,.119,c)
        for j in range(int((b-a)/1.08)):
            x=a+.594+j*1.08
            m.frame(x,.79,.135,.98,.705,.07,.034,sea)
            m.star(x,.79,.18,.177,old)
            if x>1.51 or x<-6.51:
                for u in [-.31,0,.31]:
                    m.leaf(x,1.419,.113,u,1.522-abs(u)*2,.082,.079,lagoon)
    m.ship("south")

def compass():
    m=Shop()
    def pt(a,r,y):return (sin(a)*r,y,-cos(a)*r)
    m.disc(0,0,0,3.23,.008,night,96)
    for j in range(64):
        a=tau*j/64
        b=a+tau/64
        for i,(r,w) in enumerate([(1.46,1.46),(2.58,1.12),(2.73,.15),(3.09,.36),(3.21,.12)]):
            cols=[(lagoon,slate),(night,ink),(gold,old),(slate,lagoon),(old,gold)]
            f=[pt(a,r,.006),pt(b,r,.006),pt(b,r-w,.006)]
            if r!=w:f.append(pt(a,r-w,.006))
            m.face(f,cols[i][j%2])
        if j%4:m.tube(pt(a,3.02,.01),pt(a,2.924 if j%2 else 2.821,.01),.014,pearl)
    for j in range(16):
        a=j*tau/16
        for s in S:
            r=[2.994,1.527,2.241,1.527][j%4]
            y=.012 if j%2 else .016
            m.face([pt(a,.303,y),pt(a+s*.199,.869,y),pt(a,r,y)],(pearl if s<0 else gold) if not j%2 else (sea if s<0 else foam))
        if j%2:
            for s in S:
                m.face([pt(a,1.781,.012),pt(a+s*.046,2.031,.012),pt(a,2.301,.012)],gold if s==1 else old)
    for r,c in [(.45,gold),(.35,ink),(.31,sea),(.23,foam)]:m.disc(0,.02+(1-r)*.012,0,r,.004,c,32)
    m.ship("compass")

def fixtures():
    m=Shop()
    m.oval(0,0,.057,.193,.298,old,20,.156)
    m.oval(0,0,.07,.15,.259,lagoon,20)
    m.strand([(0,.01,.064),(0,-.125,.19),(0,-.137,.344),(0,-.031,.421)],.034,gold)
    m.lathe(0,.421,[(-.076,.038,old),(-.048,.115,gold),(.038,.157,pearl),(.181,.14,ice),(.207,.142,gold),(.28,.035,sea)],10)
    for k in range(5):
        a=tau*k/5
        m.strand([(r*cos(a),h,.421+r*sin(a)) for h,r in [(-.046,.115),(.038,.16),(.204,.143),(.289,.025)]],.009,old)
    m.dot(0,.295,.421,.046,pearl)
    m.ship('lantern')
    m=Shop()
    m.lathe(0,0,[(0,.63,night),(.067,.7,gold),(.095,.68,lagoon),(.261,.524,old),(.291,.551,gold),(.326,.431,blue)],32)
    for i in range(22):
        def pt(j,t,back):
            a=(j-11)*.125
            if back:
                return (.828*t*sin(a),.34+t*(.294+.835*cos(a)), -.414-t*.254+.104*t*sin(a)**2)
            return (.896*t*sin(a),.342+.168*t**3,-.448+1.245*t*cos(a))
        for back in [True,False]:
            for j in range(5):
                a,b=j/5,(j+1)/5
                f=[pt(i,b,back),pt(i+1,b,back),pt(i+1,a,back)]
                if j:f.append(pt(i,a,back))
                m.face(f,[blue,sea,foam,ice,pink][j] if i%2 else [lagoon,violet,blue,foam,pearl][j])
            m.tube(pt(i,1,back),pt(i+1,1,back),.024,gold)
            if i%2==0:m.strand([pt(i,j/5,back) for j in range(6)],.011,pearl)
    m.ship("oyster")

if __name__=='__main__':
    fixtures()
    bay()
    stand()
    ladder()
    vault()
    arcade()
    compass()
