"""Grandma White's Notions. Blender 3.6 -b --factory-startup -P art_pipeline/notions.py"""
from pathlib import Path
from math import sin,cos,pi,tau
from random import Random
import sys
sys.path.insert(0,str(Path(__file__).parent))
import hallows as kit
from hallows import Shop,ROOT,tint
kit.OUT=ROOT/'assets/models/parlour'
S=(-1,1)
ink='291530'
plum='4d2447'
berry='932958'
rose='df4269'
pink='ff91a6'
cream='fff0c5'
gold='ffc25a'
brass='bc6839'
wood='733749'
oak='9b4943'
jade='216064'
teal='60c3ab'
snow='fff6f0'
pearl='eccfe7'
lilac='ac87bd'
skin='ffbd91'
yarns=[rose,pink,gold,cream,teal,'56a4ca',lilac,'88488e']


def hoop(m,x,y,z,r,t,c,n=24):
    m.strand([(x+r*cos(i*tau/n),y+r*sin(i*tau/n),z) for i in range(n+1)],t,c)


def button(m,x,y,z,r,c):
    m.oval(x,y,z,r,r,c,16,r*.26)
    m.oval(x,y,z+.002,r*.74,r*.74,tint(c,.72))
    m.oval(x,y,z+.004,r*.64,r*.64,c)
    for s in S:
        for t in S:m.oval(x+.21*r*s,y+.21*r*t,z+.006,.124*r,.124*r,ink,7)


def bloom(m,x,y,z,r):
    for s in S:
        m.leaf(x,y,z,s*r*1.51,-r*.68,0,r*.49,teal)
        m.leaf(x,y,z,s*r*1.26,r*1.19,-.023,r*.45,jade)
    for j in range(6):
        a=tau*j/6
        m.soft(x+r*.49*cos(a),y+r*.49*sin(a),z,r,r,r*.69,rose if j%2 else 'bd295d',.84,7,5)
    m.oval(x,y,z+r*.42,r*.66,r*.64,berry,12,r*.27)
    m.curl(x,y,z+r*.45,r*.66,1,pink,r*.11)


def keeper():
    m=Shop()
    m.soft(0,.83,0,.87,1.14,.61,berry,.68)
    m.soft(0,1.14,.043,.706,.575,.554,rose,.72)
    m.soft(0,1.12,.119,.515,.47,.488,pink,.66)
    for s in S:
        m.soft(s*.287,1.27,0,.362,.34,.55,plum,.7)
        for j in range(7):
            t=j/6
            m.dot(s*(.086+.292*t),1.226+.06*t,.336-.148*t*t,.026,cream)
            m.dot(s*(.09+.285*t),1.181+.056*t,.336-.132*t*t,.009,gold)
    button(m,0,1.226,.379,.076,gold)
    for j in range(4):m.dot(0,1.115-j*.06,.356,.016,berry)
    m.ship('seamstress_body')

    m=Shop()
    # Rounded cheeks, carefully flattened around the eyes for the wire frames.
    m.soft(0,.268,-.072,.895,.804,.724,lilac,.8,24,14)
    smooth=len(m.faces)
    m.soft(0,.223,.041,.774,.629,.686,skin,.68,36,20)
    end=len(m.faces)
    m.soft(0,.635,-.078,.36,.153,.386,berry,.64)
    m.soft(0,.72,-.106,.428,.312,.407,pearl,.87)
    for j in range(7):
        a=tau*j/7
        m.soft(.128*cos(a),.742,-.103+.118*sin(a),.198,.307,.196,snow if j%2 else 'fbe2ec',.94,10,8)
    for s in S:
        m.tube((s*.068,.61,-.171),(s*.288,.835,-.14),.012,brass)
        m.dot(s*.288,.835,-.14,.039,rose if s>0 else teal)
        m.soft(s*.111,.62,.112,.212,.144,.114,rose,.46)
        m.oval(s*.114,.62,.176,.06,.013,berry)
        for j in range(6):
            t=j/5
            m.soft(s*(.07+.32*t),.509-.221*t*t,.206-.137*t*t,.248-.064*t,.244+.057*t,.238,
                   snow if j%2==0 else 'ffe7ef',.87,12,9)
        for j in range(4):
            m.soft(s*(.368+.029*sin(j)),.31-.108*j,.013-.061*j,.196,.222,.272,pearl if j%2 else snow,.88,12,7)
        m.soft(s*.367,.131,.117,.138,.159,.137,'f49e82',.9)
        m.tube((s*.387,.11,.18),(s*.387,.043,.18),.009,gold)
        m.dot(s*.387,.032,.18,.041,cream)
        m.curl(s*.39,.27,.205,.063,s,lilac,.011)
        m.oval(s*.245,.121,.353,.071,.036,'fa7783')
        for j in range(3):
            x=s*(.216+.023*j)
            m.tube((x,.107,.357),(x+.007,.13,.357),.003,pink,4)
        m.strand([(s*x,y,.387) for x,y in [(.083,.363),(.124,.388),(.176,.391),(.223,.375)]],.012,'8e596d')
        m.strand([(s*.292,.239,.421),(s*.36,.256,.353),(s*.422,.224,.111)],.012,brass)
        hoop(m,.153*s,.22,.419,.139,.018,wood)
        hoop(m,.153*s,.222,.433,.139,.011,gold)
        m.star(s*.24,.323,.45,.028,cream)
    m.tube((-.025,.225,.423),(.025,.225,.423),.012,brass)
    m.soft(0,.155,.385,.071,.048,.053,'ed896f',1,12,7)
    m.strand([(-.062,.073,.376),(-.034,.054,.38),(0,.048,.381),(.034,.054,.38),(.062,.073,.376)],.01,'a23651')
    bloom(m,-.302,.47,.31,.092)
    m.ship('seamstress_head',range(smooth,end))

    m=Shop()
    for s in S:
        x=.15*s
        m.oval(x,0,0,.092,.103,snow,24,.037)
        m.oval(x,-.003,.003,.069,.096,jade,20)
        m.oval(x,-.013,.005,.058,.083,teal)
        m.oval(x,.013,.007,.05,.075,ink)
        m.oval(x-.022,.045,.01,.022,.026,snow)
        m.oval(x+.023,-.026,.011,.011,.014,cream)
        m.strand([(x+s*u,v,.012) for u,v in [(-.087,.023),(-.062,.079),(-.012,.103),(.052,.091),(.116,.111),(.083,.064),(.089,.014)]],.013,ink)
    m.ship('seamstress_eyes')
    m=Shop()
    for s in S:
        m.strand([(s*(.15+u),v,0) for u,v in [(-.079,.008),(-.042,-.024),(.016,-.035),(.063,-.019),(.094,.008)]],.012,ink)
    m.ship('seamstress_lids')

    for s in S:
        m=Shop()
        m.soft(s*.024,-.045,.052,.256,.239,.262,plum,.75)
        m.strand([(0,-.045,.093),(-s*.062,-.083,.267)],.103,berry)
        for z,c in [(.236,rose),(.268,gold),(.289,cream)]:
            m.soft(-s*.065,-.087,z,.21,.207,.052,c,.73,12,7)
        m.soft(-s*.101,-.093,.357,.166,.152,.156,skin,.74)
        for j in range(3):
            m.soft(-s*(.09+.026*j),-.055-.036*j,.422,.081,.047,.062,skin,.7,9,5)
        m.dot(-s*.162,-.042,.366,.046,skin)
        if s==1:
            m.tube((-.193,-.19,.407),(-.112,.029,.416),.006,'ced6ec')
            m.dot(-.112,.03,.416,.015,rose)
        m.ship('seamstress_needle' if s==1 else 'seamstress_sleeve')


def plaque(m,y,z,w,h):
    for i,c in enumerate([ink,brass,gold,plum]):
        a,b=w-i*.028,h-i*.025
        m.poly([(-a,y),(-a+b*.73,y-b),(a-b*.73,y-b),(a,y),(a-b*.73,y+b),(-a+b*.73,y+b)],z+i*.018,c,.08 if not i else .018)
    for s in S:
        button(m,(w-.23)*s,y,z+.085,h*.4,rose)
        m.star(s*(w-.376),y,z+.063,h*.16,cream)


def entrance():
    m=Shop()
    rng=Random(338)
    # Split stone arch with a rose trellis, two carriage lamps and pearl swags.
    m.box(0,2.955,-.09,3.54,.51,.36,plum)
    for s in S:
        for i in range(9):
            x=(1.73-max(i-6,0)*.13)*s
            y=.14+.358*i
            m.soft(x,y,.043,.63+rng.uniform(0,.18),.64,.61+rng.random()*.25,
                   rng.choice(['65304e','77395c','90445f','693551']),.53,7,5)
            m.soft(s*(1.93-.13*max(i-6,0)),y-.07,.12,.429,.442,.424,'58304c',.54,7,5)
        for i in range(4):
            m.soft(s*(.25+i*.41),2.981,.06,.803,.696,.624,'723555' if i%2 else plum,.55,7,5)
        m.strand([(s*x,y,.207) for x,y in [(1.365,0),(1.365,2.19),(1.293,2.475),(.939,2.733),(0,2.75)]],.028,gold)
        def vine(i):
            return (s*(1.679+.15*sin(i*.47)-.046*max(0,i-27)),.065+i*.089,.438)
        m.strand([vine(i) for i in range(35)],.021,jade)
        for j in range(34):
            x,y,z=vine(j)
            m.leaf(x,y,z,(-1)**j*.174,.123,.026,.068,teal if j%3 else '53926a')
            if j in (2,6,16,27,32):bloom(m,x,y,z+.046,.104 if j%2 else .139)
            elif j in (11,29):button(m,x,y,z+.037,.139,gold)
        x=s*1.71
        m.tube((x,2.226,.161),(x,2.226,.638),.037,ink)
        m.lathe(x,.603,[(1.59,.015,gold),(1.722,.169,brass),(1.768,.169,gold),(2.066,.134,'fff499'),
                          (2.094,.171,gold),(2.208,.048,plum),(2.264,.024,gold)],8)
        for i in range(4):
            a=i*pi/2+pi/4
            m.tube((x+.165*cos(a),1.765,.603+.165*sin(a)),(x+.137*cos(a),2.078,.603+.137*sin(a)),.015,brass)
        m.dot(x,1.594,.606,.046,gold)
        def swag(t):return (s*(.77+t*1.28),2.992+.153*t-.358*sin(pi*t),.504)
        m.strand([swag(i/18) for i in range(19)],.011,gold)
        for i in range(17):m.dot(*swag(i/16),.038 if i%2 else .029,cream if i%2 else gold)
    plaque(m,2.947,.529,1.54,.281)
    m.ship('notions_arch')


def spool(m,x,y,z,r,c):
    for h,a,b in [(.189,1,brass),(1.43,.839,c),(2.692,1,gold)]:
        m.disc(x,y+h*r,z,r*a,r*(2.34 if a<1 else .378),b,12)
    for h in [.66,1.05,2.21]:m.disc(x,y+h*r,z,r*.858,r*.083,tint(c,1.22),12)
    m.disc(x,y+2.892*r,z,r*.36,r*.04,wood,10)


def shop():
    m=Shop()
    m.box(0,1.53,-3.622,3.38,3.06,.16,ink)
    m.box(0,3.055,-1.86,3.49,.138,3.72,wood)
    m.box(0,-.069,-1.864,3.54,.131,3.73,wood)
    for i in range(9):
        m.box(0,-.009,-.311-i*.196,3.23,.018,.191,wood if i%2 else oak)
    for w,y,c in [(2.229,.003,plum),(2.129,.005,gold),(2.069,.007,berry),(1.809,.009,plum),(1.77,.011,berry)]:
        m.box(0,y,-.839,w,.003,2.119,c)
    for s in S:
        for j in range(18):
            m.box(.952*s,.012,.148-j*.112,.038,.004,.059,cream)
        side=Shop()
        side.box(0,1.51,0,3.745,3.02,.178,jade)
        for j in range(5):
            x=-1.48+j*.738
            side.box(x,1.536,.096,.697,2.881,.028,'194251')
            side.frame(x,1.5,.124,.63,2.753,.028,.025,'448488')
            for y in [.52,1.555,2.552]:side.star(x,y,.151,.102,brass)
        for y in [.083,.863,2.83]:side.box(0,y,.13,3.75,.076,.058,brass)
        m.place(side,1.729*s,0,-1.792,-90*s)
        # Stock shelves flanking a central fanlight.
        x=s*.938
        for j in range(5):
            y=.71+j*.406
            m.box(x,y,-3.345,1.068,.066,.406,oak)
            m.box(x,y,-3.138,1.068,.019,.026,gold)
            if j in (0,3):
                for i in range(2):m.drawer(x-.262+i*.524,y+.204,-3.26,.512,.314,wood)
            elif j==2:
                for i in range(2):
                    for k in range(4):
                        m.soft(x-.26+i*.52,y+.078+k*.079,-3.336,.462,.083,.335,yarns[(i*4+k)%8],.33,9,5)
            else:
                for i in range(6):
                    spool(m,x-.415+.166*i,y+.034,-3.312,.074,yarns[(i+j*s)%8])
        for a in [.39,1.482]:m.box(a*s,1.622,-3.333,.072,2.059,.421,wood)
        # Gathered velvet curtains and turned columns.
        for j in range(9):
            def pt(t,k):
                f=sin(pi*t)
                return (s*(1.47-.751*(1-t)**5-k*.04*(1-.83*f)),2.89-1.914*t,-2.389+.067*(k%2))
            for k in range(12):
                m.face([pt(j/9,k),pt(j/9,k+1),pt((j+1)/9,k+1),pt((j+1)/9,k)],berry if k%2 else rose)
        m.box(s*1.381,1.782,-2.359,.27,.084,.218,gold)
        button(m,s*1.354,1.78,-2.236,.079,teal)
        m.lathe(s*1.49,-1.95,[(0,.136,plum),(.174,.136,oak),(.211,.101,gold),(.927,.084,wood),(1.061,.136,gold),
                                 (1.144,.086,brass),(2.45,.075,wood),(2.522,.128,gold),(2.778,.154,oak)],12)
    m.oval(0,2.076,-3.48,.528,.605,jade)
    hoop(m,0,2.103,-3.455,.492,.024,gold)
    for i in range(12):
        a=i*pi/6
        m.tube((0,2.103,-3.435),(.489*sin(a),2.103+.489*cos(a),-3.435),.01,brass)
    m.box(0,2.861,-1.984,3.16,.268,.248,plum)
    for i in range(13):
        x=(i-6)*.237
        m.oval(x,2.723,-1.853,.124,.132,rose if i%2 else berry,14,.093)
        m.star(x,2.681,-1.839,.047,cream)
    m.box(0,2.818,-1.846,3.14,.036,.05,gold)
    m.ship('notions_atelier')


def counter():
    m=Shop()
    for x,w,h,n in [(-1.01,.884,.748,2),(.44,2.016,1.0,4)]:
        m.box(x,h*.5,-2.26,w,h,.612,plum)
        for y,d,c in [(.048,.092,wood),(.101,.019,gold),(h-.144,.032,brass),(h-.08,.087,oak),(h-.019,.038,gold)]:
            m.box(x,y,-2.216,w,d,.724,c)
        m.box(x,h-.016,-2.215,w-.036,.039,.701,jade)
        for i in range(n):
            a=x+w*((i+.5)/n-.5)
            m.box(a,h*.475,-1.942,w/n-.025,h-.286,.058,wood)
            m.frame(a,h*.475,-1.902,w/n-.068,h-.329,.021,.019,brass)
            m.box(a,h*.475,-1.893,w/n-.122,h-.392,.016,plum)
            button(m,a,h*.475,-1.858,.105,[teal,rose,gold][i%3])
            for s in S:m.star(a+s*.134,h*.475,-1.877,.028,cream)
    # Bell, sewing machine with handwheel, thread reels, cushion and pins.
    m.disc(.44,1.036,-2.019,.119,.062,ink)
    m.lathe(.44,-2.019,[(1.065,.117,brass),(1.09,.117,gold),(1.164,.073,gold),(1.182,.014,cream),(1.216,.014,brass)])
    m.disc(.44,1.218,-2.019,.034,.016,gold)
    m.soft(.891,1.046,-2.32,.605,.088,.295,ink,.26)
    m.soft(1.04,1.218,-2.33,.184,.349,.198,ink,.48)
    m.soft(.886,1.37,-2.33,.497,.148,.192,ink,.42)
    m.soft(.666,1.32,-2.33,.124,.216,.164,ink,.44)
    m.box(.85,1.339,-2.229,.27,.013,.015,gold)
    m.tube((.666,1.275,-2.33),(.666,1.09,-2.33),.009,cream)
    hoop(m,1.116,1.348,-2.219,.112,.021,gold)
    button(m,1.116,1.348,-2.189,.05,brass)
    spool(m,.943,1.446,-2.331,.04,rose)
    for i in range(3):spool(m,1.028+i*.132,1.004,-2.012,.058,yarns[i+2])
    for j in range(7):
        a=j*tau/7
        m.soft(-.411+.067*cos(a),1.071,-2.135+.067*sin(a),.115,.132,.115,rose,.88,8,6)
        pt=(-.411+.125*cos(a),1.226+.034*sin(a*3),-2.135+.125*sin(a))
        m.tube((-.411,1.085,-2.135),pt,.004,cream,4)
        m.dot(*pt,.017,yarns[j])
    # Embroidery hoop just below her needle.
    m.disc(.021,1.032,-2.14,.215,.039,cream)
    m.ring(.021,1.052,-2.14,.216,.216,.018,brass,1)
    for i in range(8):
        a=i*tau/8
        m.disc(.021+.092*cos(a),1.055,-2.14+.092*sin(a),.045,.007,rose,9)
    m.disc(.021,1.055,-2.14,.059,.008,gold,12)
    m.ship('notions_counter')


def millwork():
    m=Shop()
    plaque(m,2.682,.317,1.054,.231)
    for s in S:
        for x in [.26,.76,1.269]:
            m.box(s*x,1.28,.26,.038,2.29,.042,wood)
            m.box(s*x,1.28,.285,.011,2.29,.011,brass)
        bloom(m,s*1.12,2.665,.34,.125)
        m.box(s*1.329,1.303,.263,.081,2.52,.087,wood)
    for j in range(6):
        y=.155+j*.44
        m.box(0,y,.259,2.649,.058,.064,wood)
        m.box(0,y+.014,.294,2.654,.01,.015,gold)
        for i in range(6):m.dot((i-2.5)*.507,y,.302,.026,gold)
    m.ship('haberdashery_trim')
    m=Shop()
    for r,c,z in [(.217,brass,.221),(.197,gold,.227),(.187,ink,.231),(.166,cream,.235)]:
        m.oval(0,1.95,z,r,r,c,32,.017)
    for i in range(12):
        a=i*pi/6
        m.tube((.117*sin(a),1.95+.117*cos(a),.24),(.155*sin(a),1.95+.155*cos(a),.24),.008,wood)
    for x,y in [(.077,.043),(-.065,.118)]:m.tube((0,1.95,.25),(x,1.95+y,.25),.011,ink)
    m.dot(0,1.95,.259,.019,rose)
    for s in S:
        m.box(.211*s,.97,.169,.025,1.478,.024,brass)
        m.curl(s*.119,2.273,.21,.075,s,gold)
    button(m,0,2.311,.219,.068,rose)
    m.ship('parlour_dial')
    m=Shop()
    def cord(t):return (3.2*(t-.5),-.288*sin(pi*t),0)
    m.strand([cord(i/24) for i in range(25)],.013,wood)
    for i in range(19):
        x,y,z=cord((i+1)/20)
        m.dot(x,y,z,.028,cream)
        if i%4==1:
            m.tube((x,y,0),(x,y-.109,0),.007,brass)
            button(m,x,y-.16,0,.066,yarns[i%7])
        if i%4==3:m.star(x,y-.059,.01,.055,gold)
    m.ship('button_garland')



def fireside():
    m=Shop()
    # Delft tiles, button rosettes, grate and glazed bricks.
    for j in range(6):
        for i in range(5):
            x=(i-2)*.269
            m.box(x,.102+.135*j,.012,.26,.126,.029,[plum,ink,'3c1d32'][(j+i*2)%3])
    for x in S:
        m.box(x*.811,.588,.182,.368,1.129,.069,wood)
        for j in range(4):
            y=.186+.273*j
            m.box(x*.811,y,.222,.288,.26,.041,jade if j%2 else plum)
            m.frame(x*.811,y,.244,.269,.246,.015,.011,brass)
            button(m,x*.811,y,.261,.076,rose if j%2 else teal)
        for y in [.067,1.135]:
            m.box(x*.811,y,.179,.395,.096,.226,brass)
            m.box(x*.811,y+.026,.184,.406,.022,.229,gold)
        m.box(.598*x,.447,.201,.071,.802,.093,brass)
    m.box(0,.996,.216,1.294,.336,.118,plum)
    m.frame(0,.996,.286,1.268,.312,.028,.016,brass)
    for x in S:
        m.curl(.335*x,1.012,.302,.104,x,gold,.011)
        m.star(x*.512,.991,.309,.067,gold)
        m.leaf(x*.089,.972,.303,.167*x,.079,0,.042,teal)
    bloom(m,0,1,.319,.123)
    m.box(0,1.218,.123,2.17,.072,.431,wood)
    m.box(0,1.203,.338,2.18,.014,.018,gold)
    for i in range(4):
        r=.069
        m.tube((-.452+.043*i,.098+i*.038,.156),(.456-.051*i,.094+i*.046,.114),r,wood if i%2 else oak,9)
    for i in range(9):
        x=(i-4)*.119
        m.tube((x,.045,.257),(x,.278,.331),.015,ink)
        m.dot(x,.278,.331,.025,brass)
    m.box(0,.147,.304,1.057,.036,.029,ink)
    m.ship('notions_hearth')
    m=Shop()
    for i in range(7):
        x=(i-3)*.113
        h=[.319,.463,.286,.587,.43,.382,.24][i]
        for j,c in enumerate(['f1451c','ff9323','ffec66']):
            w=.119-.029*j
            z=.208+.032*j
            m.poly([(x+w*u,.177+h*(1-j*.265)*v) for u,v in [(-.6,0),(-.99,.26),(-.61,.673),(-.32,.46),(.34,1),(.54,.544),(.97,.295),(.77,0)]],z,c,.031)
    m.ship('teacup_flames')
    m=Shop()
    # Scalloped tea cloth with stitched ribbon edging.
    for side in S:
        for n,z in [(27,.556),(9,1.674)]:
            row=Shop()
            w=3.33 if n==27 else 1.1
            row.box(0,.661,z,w,.151,.031,berry)
            for y in [.603,.72]:row.box(0,y,z+.019,w,.014,.011,gold)
            for i in range(n):
                x=((i+.5)/n-.5)*w
                row.oval(x,.586,z+.018,.063,.061,cream,10,.019)
                row.oval(x,.565,z+.023,.021,.021,rose,8)
                if i%3==1:button(row,x,.665,z+.031,.046,teal)
                else:row.star(x,.661,z+.038,.028,pink)
            m.place(row,0,0,0,90*side if n==9 else (0 if side==1 else 180))
    m.ship('tea_edging')


if __name__=='__main__':
    fireside()
    keeper()
    entrance()
    shop()
    counter()
    millwork()
