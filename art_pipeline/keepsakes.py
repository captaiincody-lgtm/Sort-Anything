"""Blender 3.6 -b --factory-startup -P art_pipeline/keepsakes.py
The haberdasher's cabinet and tea service. Local +Z faces the guest, Y up.
"""
import sys
from pathlib import Path
from math import sin,cos,tau,pi
from random import Random
sys.path.insert(0,str(Path(__file__).parent))
from notions import (Shop,S,hoop,button,bloom,tint,ink,plum,berry,rose,pink,cream,gold,
                     brass,wood,oak,jade,teal,snow,lilac)

blue='324685'
sky='84cee5'
biscuit='e08c45'
jam='a41946'
choc='672e34'
leaf='599154'


def drawers():
    for j,c in enumerate([jade,berry,'51407d']):
        m=Shop()
        # Open box, silk lining, recessed glazed front and label surround.
        m.box(0,.03,.016,.447,.035,.41,wood)
        m.box(0,.178,-.181,.446,.329,.024,wood)
        m.box(0,.19,-.164,.423,.299,.014,c)
        m.box(0,.145,.016,.418,.023,.369,c)
        for s in S:
            m.box(s*.212,.18,.021,.023,.337,.386,oak)
            m.box(s*.211,.341,.021,.026,.016,.389,brass)
            m.box(s*.204,.247,.212,.043,.223,.041,wood)
            m.box(s*.206,.241,.237,.021,.201,.013,c)
            for y in [.17,.317]:m.dot(s*.207,y,.25,.007,gold)
        m.box(0,.085,.213,.446,.146,.047,wood)
        m.box(0,.349,.213,.447,.035,.049,wood)
        m.frame(0,.19,.24,.437,.339,.009,.009,brass)
        m.frame(0,.244,.241,.377,.188,.009,.011,gold)
        m.box(0,.087,.241,.419,.124,.012,c)
        m.box(.052,.094,.25,.285,.095,.011,brass)
        m.box(.052,.094,.257,.264,.078,.006,cream)
        for a in range(18):
            m.box(-.19+a*.022,.038,.255,.012,.004,.004,pink)
        for a in range(2):
            m.oval(-.139,.094,.254+.003*a,.052-.009*a,.052-.009*a,[gold,ink][a],20,.009)
        # Brass bail with turned pivots.
        for s in S:
            m.tube((s*.094,.04,.251),(s*.094,.04,.304),.009,brass)
            m.dot(s*.094,.04,.304,.013,gold)
        m.tube((-.091,.04,.304),(.091,.04,.304),.009,gold,10)
        m.tube((-.065,.04,.304),(.065,.04,.304),.013,brass,10)
        for s in S:
            m.tube((s*.048,.04,.304),(s*.057,.04,.304),.014,gold,10)
        m.ship('spool_drawer_%d'%j)
    m=Shop()
    for i in range(5):
        a=i*tau/5
        m.leaf(0,0,0,.061*sin(a),.061*cos(a),0,.021,gold)
    m.dot(0,0,.012,.019,cream)
    m.ship('spool_rosette')


def tin():
    m=Shop()
    m.disc(0,.011,0,.19,.017,blue)
    m.disc(0,.021,0,.178,.008,'292042')
    m.lathe(0,0,[(.012,.191,blue),(.029,.191,brass),(.033,.189,gold),(.152,.189,blue),(.16,.192,gold),
                 (.171,.192,brass),(.177,.181,gold),(.025,.181,'4b558a')],36)
    for i in range(12):
        a=30*i
        med=Shop()
        med.oval(0,.093,.193,.043,.05,gold,14,.008)
        med.oval(0,.093,.195,.037,.044,ink if i%2 else '34668f',14)
        if i%2:
            button(med,0,.093,.204,.028,rose)
        else:
            for k in range(6):
                b=k*tau/6
                med.oval(.018*sin(b),.093+.019*cos(b),.199,.009,.012,cream,7)
            med.dot(0,.093,.2,.012,gold)
        for y in [.047,.139]:med.dot(.046,y,.185,.006,cream)
        m.place(med,0,0,0,a)
    m.ship('biscuit_tin')

    m=Shop()
    for y,r,h,c in [(0,.2,.026,blue),(.012,.201,.009,gold),(.018,.194,.007,blue),(.022,.163,.005,'397191'),
                    (.025,.139,.006,gold),(.028,.132,.004,cream),(.031,.112,.005,blue)]:
        m.disc(0,y,0,r,h,c,36)
    for j in range(30):
        t=j*tau/30
        m.dot(.175*sin(t),.024,.175*cos(t),.006,gold if j%2 else snow)
        if j%3==0:m.disc(.15*sin(t),.027,.15*cos(t),.01,.006,pink,8)
    # Tea rose and two leaves embossed on the lid.
    for s in S:
        m.tube((.006,.038,.082),(s*.042,.038,-.034),.004,teal)
        for j in range(4):m.disc(s*(.019+j*.011),.037,.054-.005*j,.017,.007,teal,8)
    for i in range(7):
        a=i*tau/7
        m.disc(.037*sin(a),.041,-.023+.035*cos(a),.029,.007,rose if i%2 else pink,10)
    m.disc(0,.047,-.023,.038,.007,jam,14)
    m.strand([((.01+.001*j)*cos(j*.52),.052,-.023+(.01+.001*j)*sin(j*.52)) for j in range(24)],.003,pink)
    m.ship('biscuit_lid')


def china(m,x,y,z,r,c):
    m.lathe(x,z,[(y,r*.49,cream),(y+.008,r*.63,c),(y+.021,r,gold),(y+.026,r,gold),
                 (y+.026,r*.95,c),(y+.015,r*.68,c),(y+.011,r*.52,cream)],20)
    m.disc(x,y+.009,z,r*.54,.005,cream,20)
    for j in range(12):
        a=tau*j/12
        m.dot(x+r*.852*sin(a),y+.023,z+r*.852*cos(a),r*.04,cream)


def handle(m,x,y,z,r,c):
    m.strand([(x+r*(.9+.61*cos(a*pi/12)),y+r*(.19+.55*sin(a*pi/12)),z) for a in range(-7,8)],r*.075,c)


def cup(m,x,y,z,c):
    china(m,x,y,z,.094,c)
    m.lathe(x,z,[(y+.012,.032,cream),(y+.019,.034,gold),(y+.026,.033,cream),(y+.049,.054,c),
                 (y+.069,.061,c),(y+.098,.064,cream),(y+.102,.064,gold),(y+.103,.059,gold),(y+.087,.056,cream)],16)
    m.disc(x,y+.086,z,.058,.003,'984128',16)
    for i in range(8):
        a=tau*i/8
        m.dot(x+.059*sin(a),y+.064,z+.059*cos(a),.005,gold)
    handle(m,x,y+.049,z,.059,gold)
    m.oval(x,y+.064,z+.065,.014,.014,cream,10,.006)
    m.star(x,y+.064,z+.066,.011,rose)


def pot(m,x,y,z,r,c,mouse=False):
    m.lathe(x,z,[(y,.58*r,cream),(y+.08*r,.65*r,gold),(y+.13*r,.6*r,cream),(y+.29*r,.85*r,c),
                 (y+.66*r,r,c),(y+.88*r,.982*r,cream),(y+1.15*r,.819*r,cream),
                 (y+1.28*r,.55*r,c),(y+1.34*r,.577*r,gold),(y+1.39*r,.51*r,gold)],18)
    m.disc(x,y+1.36*r,z,.51*r,.028*r,ink,18)
    if not mouse:
        m.lathe(x,z,[(y+1.39*r,.528*r,c),(y+1.46*r,.568*r,cream),(y+1.56*r,.346*r,c),(y+1.61*r,.13*r,gold)],16)
        m.dot(x,y+1.66*r,z,.148*r,gold)
    for j in range(16):
        a=j*tau/16
        m.dot(x+.94*r*sin(a),y+.976*r,z+.94*r*cos(a),r*.052,rose if j%2 else teal)
    handle(m,x,y+.6*r,z,r,gold)
    spout=[(-.68,.52,.26),(-1.08,.68,.2),(-1.24,1.15,.136),(-1.52,1.358,.096),(-1.602,1.43,.14)]
    for i,((u,v,w),(a,b,d)) in enumerate(zip(spout,spout[1:])):
        m.tube((x+u*r,y+v*r,z),(x+a*r,y+b*r,z),w*r,gold if i==3 else cream,10)
        m.dot(x+u*r,y+v*r,z,w*r,cream)
    bloom(m,x,y+.61*r,z+r,r*.222)


def tart(m,x,y,z,r):
    m.disc(x,y+r*.24,z,r,.445*r,biscuit,12)
    m.disc(x,y+r*.482,z,r*.86,r*.09,jam,16)
    for i in range(11):
        a=i*tau/11
        m.dot(x+r*.876*sin(a),y+.46*r,z+r*.876*cos(a),r*.151,gold)
    m.dot(x-.2*r,y+r*.56,z,.15*r,pink)


def macaron(m,x,y,z,r,c):
    m.disc(x,y+.49*r,z,.975*r,.243*r,cream,12)
    for h in [.233,.79]:
        m.soft(x,y+h*r,z,r*2,.53*r,r*2,c,.65,12,5)
        m.disc(x,y+(.39 if h<.5 else .62)*r,z,r,.074*r,tint(c,.86),14)


def tea():
    m=Shop()
    y=.755
    pot(m,-1.068,y,.024,.124,berry)
    pot(m,1.041,y,-.064,.122,teal)
    for j,(x,z) in enumerate([(-1.293,.349),(-.48,.344),(.144,.368),(1.195,.346),(-1.346,-.35),(-.77,-.36),(-.08,-.36),(.585,-.35),(1.328,-.32)]):
        cup(m,x,y,z,[rose,jade,lilac,sky][j%4])
    x,z=-.401,-.047
    m.tube((x,y,z),(x,y+.467,z),.008,gold)
    for i,(h,r) in enumerate([(.004,.19),(.176,.145),(.327,.108)]):
        china(m,x,y+h,z,r,[berry,teal,pink][i])
        for j in range(7-2*i):
            a=j*tau/(7-2*i)
            u,v=x+r*.62*sin(a),z+r*.62*cos(a)
            if j%3==0:tart(m,u,y+h+.019,v,.039)
            elif j%3==1:macaron(m,u,y+h+.02,v,.035,[rose,teal,lilac][i])
            else:
                m.disc(u,y+h+.04,v,.033,.044,choc,12)
                for k in range(3):m.disc(u,y+h+.068+.01*k,v,.032-.008*k,.014,cream,12)
                m.dot(u,y+h+.095,v,.012,jam)
    hoop(m,x,y+.468,z,.032,.006,gold,12)
    china(m,.637,y,-.044,.141,jade)
    for j in range(5):
        a=j*tau/5
        tart(m,.637+.079*sin(a),y+.018,-.044+.079*cos(a),.041)
    # Sugar cubes and a gold key.
    china(m,-.746,y,-.06,.098,pink)
    for j in range(5):
        m.box(-.746+.041*(j%2-.5),y+.043+.041*(j//4),-.06+.041*((j//2)%2-.5),.04,.04,.04,snow)
    for j in range(14):
        a=j*pi/7
        m.dot(-.147+.032*sin(a),y+.007,.322+.032*cos(a),.008,gold)
    m.box(-.049,y+.008,.322,.143,.014,.016,gold)
    for x in [-.021,.012]:m.box(x,y+.008,.338,.014,.014,.043,gold)
    m.ship('high_tea')

    m=Shop()
    pot(m,0,0,0,.122,'49ad9c',True)
    # Dozing dormouse resting his paws on the lip.
    for s in S:
        m.soft(.057*s,.256,-.015,.074,.078,.045,oak,.92,12,7)
        m.soft(.057*s,.256,.006,.049,.05,.014,pink,.91,10,7)
    m.soft(0,.217,0,.153,.137,.141,'b76d46',.9)
    for s in S:
        m.soft(s*.029,.189,.056,.074,.052,.04,cream,.87)
        m.strand([(s*u,v,.068) for u,v in [(.017,.227),(.027,.218),(.043,.218),(.052,.227)]],.004,ink)
        m.dot(.048*s,.201,.057,.009,rose)
        for i in range(2):
            m.tube((s*.029,.194,.073),(s*.094,.186+.017*i,.071),.0017,choc,4)
        m.soft(s*.044,.166,.055,.037,.026,.046,biscuit,.9,9,5)
    m.soft(0,.204,.076,.028,.021,.019,jam,.84)
    m.lathe(0,-.007,[(.26,.066,gold),(.269,.066,gold),(.286,.041,teal),(.293,.009,jade)])
    m.dot(0,.302,-.007,.013,gold)
    m.ship('sleepy_tea')


def treats():
    m=Shop()
    china(m,0,.002,0,.115,berry)
    pts=[(-.077,.036),(.048,-.062),(.072,.062)]
    for h,k,c in [(.016,.04,biscuit),(.04,.046,cream),(.046,.051,jam),(.051,.073,biscuit),
                  (.073,.083,pink),(.083,.103,biscuit),(.103,.113,snow)]:
        for a,b in zip(pts,pts[1:]+pts[:1]):
            m.face([(x,v,z) for (x,z),v in [(a,h),(b,h),(b,k),(a,k)]],c)
        m.face([(x,k,z) for x,z in pts],c)
    for i in range(7):
        m.dot(.054,.113,-.049+i*.016,.011,cream)
        m.dot(-.064+i*.02,.107,.039+i*.0035,.005,rose)
    for x,z in [(.032,-.012),(.018,.028),(-.009,.019)]:
        m.soft(x,.129,z,.037,.037,.035,jam,.83,9,6)
        m.dot(x-.007,.136,z+.013,.005,pink)
        m.leaf(x,.144,z,.019,.011,.009,.009,leaf)
    m.tube((-.025,.107,0),(-.025,.212,0),.0035,brass)
    m.box(-.025,.198,0,.122,.049,.006,gold)
    m.box(-.025,.198,.004,.114,.042,.004,cream)
    for s in S:m.star(-.025+s*.049,.198,.008,.006,rose)
    m.ship('currant_slice')

    m=Shop()
    m.lathe(0,0,[(0,.042,jade),(.012,.049,gold),(.022,.049,jade),(.035,.061,'36b4a9'),
                 (.089,.055,teal),(.128,.042,'96ede1'),(.144,.022,teal),(.175,.019,'8bd6d2'),
                 (.179,.028,gold),(.193,.028,gold),(.196,.017,jade)],12)
    m.disc(0,.2,0,.019,.027,brass,10)
    m.disc(0,.217,0,.022,.008,biscuit,10)
    m.dot(0,.236,0,.019,jam)
    for j in range(12):
        a,b=j*pi/6,(j+1)*pi/6
        m.tube((.059*sin(a),.073,.059*cos(a)),(.048*sin(b),.03,.048*cos(b)),.0028,gold)
        m.dot(.057*sin(a),.077,.057*cos(a),.0055,cream)
    m.strand([(-.023,.052,.056),(-.022,.098,.047),(-.018,.118,.04)],.004,snow)
    m.ring(0,.159,0,.024,.024,.006,berry,1)
    for s in S:
        m.soft(s*.024,.154,.023,.041,.032,.018,rose,.53,10,5)
        m.tube((s*.012,.154,.023),(.03+s*.034,.115,.067),.0025,brass)
    m.box(.03,.092,.071,.083,.063,.006,brass)
    m.box(.03,.092,.075,.078,.056,.003,cream)
    m.ship('cordial')

def greenhouse():
    m=Shop()
    for w,h,d,z,c in [(1.38,1.674,.249,-.106,wood),(1.326,1.62,.051,.029,gold),
                       (1.293,1.583,.06,.052,cream),(1.218,1.514,.032,.076,brass)]:
        m.frame(0,1.45,z,w,h,d,.053,c)
    for x in [-.236,.236]:m.box(x,1.45,.026,.032,1.495,.044,cream)
    for y in [1.22,1.81]:m.box(0,y,.028,1.193,.034,.05,cream)
    for y in [1.22,1.81]:
        for s in S:button(m,.236*s,y,.062,.042,gold)
    m.box(0,.652,.102,1.605,.071,.313,wood)
    m.box(0,.683,.106,1.631,.023,.316,brass)
    m.box(0,2.29,.119,1.754,.089,.206,wood)
    m.box(0,2.269,.218,1.785,.022,.021,gold)
    for j in range(13):
        x=(j-6)*.126
        m.oval(x,2.206,.167,.071,.097,berry if j%2 else rose,12,.057)
        m.dot(x,2.113,.164,.016,cream)
        m.star(x,2.166,.17,.025,gold)
    for s in S:
        def drape(t,j):
            w=.51-.36*sin(pi*t*.916)**2
            return (s*(.845-w*j/18-.058*sin(pi*t)),2.238-t*1.543+.037*t*t*cos(j*.85),.12+.024*(j%2)+.046*j/18+.017*sin(pi*t*4))
        for j in range(18):
            for i in range(16):
                c=[berry,'c73662',rose,'a62652'][j%4]
                m.face([drape(u/16,v) for u,v in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]],c)
        for j in [17,18]:m.strand([drape(i/16,j) for i in range(17)],.008,cream if j==17 else gold)
        for j in range(0,19,2):m.dot(*drape(1,j),.018,cream)
        m.soft(.71*s,1.414,.146,.239,.08,.157,gold,.34,12,6)
        bloom(m,.69*s,1.413,.244,.072)
        m.tube((s*.689,1.411,.233),(s*.635,1.254,.247),.011,brass)
        m.lathe(.635*s,.247,[(1.155,.04,gold),(1.233,.018,gold),(1.256,.024,brass),(1.277,.01,cream)],9)
    for x,c in [(-.423,jade),(.328,blue)]:
        m.lathe(x,.166,[(.695,.064,c),(.758,.089,c),(.803,.079,gold),(.818,.091,c),(.841,.087,c),(.843,.067,gold)])
        for j in range(7):
            a=j*tau/7
            m.leaf(x,.818,.167,.141*cos(a),.084+.051*sin(j),.111*sin(a),.039,teal if j%2 else leaf)
        for j in range(3):
            u=x+.067*(j-1)
            v=1.023-.082*abs(j-1)
            m.tube((x,.812,.16),(u,v,.184),.007,jade)
            bloom(m,u,v,.184,.043)
    m.ship('taffeta_window')

    # A miniature garden outside each opening, deep enough for moving parallax.
    m=Shop()
    rng=Random(654)
    m.box(0,.28,-1.672,3.53,.12,3.231,'78bf73')
    m.box(0,1.71,-3.21,3.55,3.19,.13,sky)
    m.box(0,3.291,-1.68,3.62,.1,3.22,sky)
    for s in S:
        m.box(s*1.743,1.716,-1.714,.079,3.21,3.27,'91d5d7')
        m.box(s*1.611,.815,-1.66,.252,1.15,3.2,leaf)
        for j in range(6):
            x=s*(1.23+.23*sin(j))
            z=-.6-j*.383
            m.tube((x,.332,z),(x,1.46,z),.071,wood)
            for n in range(3):
                m.soft(x+.235*cos(n*2+j),1.55+.394*sin(n*2+j),z,.804,.79,.78,
                       ['558966','72bc75','aed257','ffb3a3'][rng.randrange(4)],.84,9,6)
    for i in range(6):
        m.soft(-1.82+i*.67,2.42+sin(i*4)*.3,-3.024,.897,.268,.24,snow,.81,10,6)
        m.soft(-1.68+i*.67,2.53+sin(i*4)*.3,-3.007,.502,.32,.237,snow,.97,10,6)
    m.oval(.674,2.083,-2.83,.273,.273,'fff69e',24)
    for x,y,w in [(-.54,1.959,.271),(-.286,1.643,.212),(.17,1.768,.249)]:
        m.box(x,(y+.31)*.5,-2.656,w,y-.31,w,cream)
        m.lathe(x,-2.65,[(y,w*.88,rose),(y+.045,w*.89,rose),(y+.498,.006,berry)],10)
        m.dot(x,y+.494,-2.65,.037,gold)
        m.box(x+.066,y+.559,-2.649,.143,.074,.018,rose)
        for h in [y-.17,y-.446]:
            m.oval(x,h,-2.478,.035,.075,blue)
    m.box(-.205,1.238,-2.624,.743,.391,.276,cream)
    for j in range(7):m.box(-.57+j*.121,1.473,-2.624,.071,.111,.252,cream)
    for i in range(5):
        m.soft(-1.29+.649*i,.818,-2.211,.86,.796,.66,['71ba72','4ca480','8aca71'][i%3],.63,10,6)
    for s in S:
        m.soft(.685*s,.648,-1.343,.691,.627,1.813,'41905c',.31,10,6)
        m.soft(.644*s,.935,-1.308,.626,.153,1.789,'8ec34e',.4,10,6)
        for j in range(6):
            x=.599*s
            z=-.78-j*.209
            m.soft(x,1.077,z,.278,.278,.251,leaf,.83,8,5)
            if j%2==0:bloom(m,x,1.138,z+.12,.066)
    for i in range(8):
        m.box(0,.345,-.376-i*.231,.685,.025,.207,cream if i%2 else 'd19b88')
    for i in range(14):
        x=-.689+i*.106
        h=.853+.143*sin(i*2.46)
        m.tube((x,.33,-.496),(x,h,-.484),.009,leaf)
        m.leaf(x,h-.152,-.484,(-1)**i*.151,.098,.013,.052,jade)
        if i%3==0:bloom(m,x,h,-.462,.071)
        else:
            for j in range(6):
                a=j*pi/3
                m.dot(x+.043*sin(a),h+.043*cos(a),-.481,.027,snow if i%2 else pink)
            m.dot(x,h,-.462,.031,gold)
    m.ship('queen_garden')


def upholstery():
    for kind,velvet,seat,piping in [('settee',berry,'de7290',pink),('fireside',jade,'408986',teal),('high_back','583876','9666ab',lilac)]:
        m=Shop()
        long=kind=='settee'
        w=1.036 if long else .433
        top=.58 if long else .57
        back=1.194 if long else 1.364
        m.soft(0,.303,0,2*w,.29,.754,velvet,.35,20,8)
        m.soft(0,.184,0,2*w+.022,.082,.779,wood,.26)
        m.ring(0,.211,0,w,.375,.014,brass,.25)
        for i in range(3 if long else 1):
            x=(i-1)*.581 if long else 0
            m.soft(x,top-.083,.068,.599,.166,.637,seat,.325)
            for y in [top-.131,top-.039]:m.ring(x,y,.068,.292,.31,.008,piping,.36)
        m.soft(0,.69,-.313,2*w-.064,.979,.196,wood,.45,18,8)
        m.soft(0,(back+.449)*.5,-.273,2*w-.117,back-.413,.236,velvet,.35)
        m.soft(0,back-.051,-.266,w*1.186,.247,.212,velvet,.64)
        for s in S:
            for a in S:
                x=(w-.09)*s
                m.leg(x,.302*a,.187,.037)
            m.soft(x,.546,.037,.196,.419,.779,velvet,.4)
            m.tube((x,.749,-.254),(x,.749,.337),.107,seat,14)
            m.oval(x,.748,.434,.105,.105,velvet,16,.106)
            hoop(m,x,.748,.442,.088,.007,piping,16)
            m.curl(x,.75,.446,.068,s,gold,.007)
            for j in range(5):m.dot(x,.319+.066*j,.426,.01,gold)
            if not long:
                m.soft(x,1.032,-.207,.182,.565,.325,velvet,.45)
                m.strand([(x,.8,-.037),(x,1.21,-.037),(x,1.313,-.154)],.01,piping)
            for j in range(8 if long else 4):
                u=s*(j+.5)*(w-.139)/(8 if long else 4)
                m.dot(u,.269,.376,.012,gold)
        # Upholstery tufting, brass tack border and a carved crest.
        for j in range(3):
            n=10 if long else 4
            for k in range(n-(j%2)):
                x=(k-(n-1-j%2)*.5)*(w-.182)*2/n
                y=.696+j*(back-.821)*.5
                m.oval(x,y,-.141,.025,.023,tint(velvet,.62),10,.018)
                m.dot(x,y,-.139,.012,gold)
                if j<2:
                    for s in S:
                        dx=s*(w-.182)/n
                        if abs(x+dx)<w-.159:
                            m.tube((x,y,-.15),(x+dx,y+(back-.821)*.5,-.15),.004,tint(velvet,1.24))
        path=[((w-.083)*t,back-.059+.136*(1-abs(t))+.02*cos(t*2*pi),-.202) for t in [i/16 for i in range(-16,17)]]
        m.strand(path,.034,wood)
        m.strand([(x,y+.009,z+.029) for x,y,z in path],.009,gold)
        bloom(m,0,back+.046,-.165,.073)
        if long:
            for s in S:
                x=s*.718
                c=jade if s<0 else plum
                m.soft(x,.74,-.037,.296,.334,.166,c,.424)
                m.frame(x,.739,.048,.235,.254,.009,.008,brass)
                bloom(m,x,.747,.066,.065)
        m.ship('tufted_'+kind)

    m=Shop()
    # Livery for the little card on the settee.
    m.soft(0,.228,0,.264,.334,.105,cream,.297)
    m.frame(0,.224,.055,.217,.277,.009,.007,rose)
    for s in S:
        m.dot(s*.059,.28,.056,.021,ink)
        m.dot(s*.062,.286,.074,.006,snow)
        m.oval(s*.077,.244,.057,.02,.011,pink,10)
        m.tube((s*.118,.233,0),(s*.171,.135,.046),.022,jam)
        m.dot(s*.17,.136,.045,.032,cream)
        m.tube((s*.066,.087,.002),(s*.075,.04,.09),.025,jam)
        m.soft(s*.076,.038,.117,.091,.078,.111,plum,.64)
        m.oval(s*.024,.182,.064,.032,.028,rose,12)
        m.oval(s*.066,.404,0,.034,.031,gold,10,.024)
    m.poly([(-.055,.177),(.055,.177),(0,.111)],.064,rose)
    m.strand([(-.021,.239,.06),(0,.226,.06),(.021,.239,.06)],.005,ink)
    m.poly([(-.093,.381),(-.114,.47),(-.044,.419),(0,.49),(.045,.419),(.114,.47),(.093,.381)],.044,gold,.068)
    button(m,0,.413,.061,.026,rose)
    m.ship('heart_puppet')


def curios():
    m=Shop()
    for a,h,z,c in [(.294,.51,.048,wood),(.265,.499,.06,brass),(.244,.493,.072,plum),(.214,.481,.083,berry)]:
        m.poly([(-a,0),(a,0)]+[(a*cos(i*pi/16),h+a*sin(i*pi/16)) for i in range(17)],z,c,.046)
    m.frame(0,.249,.093,.372,.421,.022,.016,gold)
    for x in [-.083,.083]:
        for y in [.148,.361]:m.frame(x,y,.104,.125,.17,.012,.011,rose)
    for s in S:
        x=s*.258
        m.lathe(x,.109,[(0,.055,wood),(.06,.055,gold),(.088,.034,brass),(.446,.035,jade),(.468,.055,gold),(.502,.055,wood)],10)
        m.disc(x,.506,.109,.055,.014,gold)
        m.dot(x,.539,.109,.032,cream)
        m.curl(.115*s,.575,.097,.06,s,gold,.007)
    button(m,0,.568,.114,.068,gold)
    m.oval(.133,.264,.13,.041,.068,brass,16,.031)
    m.dot(.133,.288,.158,.033,gold)
    m.oval(.133,.231,.136,.012,.017,ink)
    m.box(0,.019,.094,.636,.038,.196,wood)
    m.box(0,.013,.296,.431,.019,.203,jade)
    for i in range(11):m.box(-.19+.038*i,.016,.406,.016,.012,.046,gold)
    m.ship('thimble_door')

    m=Shop()
    m.lathe(0,0,[(0,.149,cream),(.046,.156,brass),(.079,.128,cream),(.193,.097,cream),(.246,.195,'efbe98'),(.276,.239,cream),(.29,.243,jam)],18)
    m.soft(0,.318,0,.53,.218,.53,rose,.824,18,10)
    m.ring(0,.284,0,.253,.253,.011,cream,1)
    for j in range(12):
        a=tau*j/12
        m.dot(.227*sin(a),.361,.227*cos(a),.032,snow)
        m.dot(.165*sin(a),.394,.165*cos(a),.016,cream)
        m.leaf(.12*sin(a),.014,.12*cos(a),.069*sin(a),.114,.069*cos(a),.032,leaf)
    for j in range(5):
        x=-.147+.052*j
        y=.452+.021*sin(j*1.9)
        m.dot(x,y,0,.052,sky if j%2 else blue)
        m.dot(x,.421,.043,.018,gold)
    m.soft(.108,.521,0,.156,.151,.142,'459aca',.85)
    for s in S:
        m.dot(.108+s*.031,.533,.063,.014,ink)
        m.dot(.112+s*.031,.537,.075,.004,cream)
        m.tube((.108+s*.031,.581,.01),(.108+s*.056,.647,.024),.006,blue)
        m.dot(.108+s*.056,.647,.024,.013,gold)
        m.oval(.108+s*.042,.512,.067,.012,.008,pink,9)
    m.strand([(.092,.502,.073),(.109,.494,.075),(.124,.502,.073)],.004,ink)
    m.ship('spotted_stool')

    m=Shop()
    m.lathe(0,0,[(0,.174,brass),(.061,.183,brass),(.109,.076,wood),(.18,.037,gold),
                 (.493,.043,wood),(.541,.081,brass),(.641,.165,wood),(.675,.212,gold),(.699,.207,wood)],12)
    m.disc(0,.69,0,.213,.029,wood,20)
    m.lathe(0,0,[(.7,.086,jade),(.761,.109,gold),(.863,.136,jade),(.955,.073,teal),(.984,.079,gold),(1.001,.092,jade)],12)
    for i in range(9):
        a=i*2.399
        u,v=.14*cos(a),.116*sin(a)
        y=1.236+.13*sin(i*3.89)
        m.tube((u*.334,.951,v*.16),(u,y,v),.008,leaf)
        m.leaf(u*.7,y-.124,v*.7,.098*cos(a),.084,.102*sin(a),.044,teal)
        if i%3!=1:bloom(m,u,y,v,.071)
        else:
            for j in range(6):
                t=tau*j/6
                m.dot(u+.034*cos(t),y+.034*sin(t),v,.032,cream)
            m.dot(u,y,v+.026,.039,snow)
            m.curl(u,y,v+.07,.028,1,pink,.008)
    m.disc(.269,.076,.074,.079,.152,blue,12)
    m.disc(.269,.151,.074,.083,.021,gold)
    m.disc(.269,.166,.074,.074,.014,jam)
    m.tube((.248,.132,.078),(.354,.369,.058),.013,brass)
    m.dot(.309,.145,.143,.023,jam)
    m.dot(.309,.126,.143,.013,jam)
    m.ship('half_painted')


if __name__=='__main__':
    drawers()
    tin()
    tea()
    treats()
    greenhouse()
    upholstery()
    curios()
