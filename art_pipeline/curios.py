"""Midnight keepsakes and gallery sculptures. Blender 3.6 --background --factory-startup -P art_pipeline/curios.py
Y up, +Z toward the viewer. Bake binder icons using art_pipeline/charm_icons.gd.
"""
from math import pi,tau,sin,cos,sqrt
from random import Random
from pathlib import Path
import sys,bpy
sys.path.insert(0,str(Path(__file__).parent))
import hallows as kit
from hallows import Shop,ROOT,tint
kit.OUT=ROOT/'assets/models/curios'
kit.OUT.mkdir(exist_ok=True)
rng=Random(1532)
rnd,pick=rng.uniform,rng.choice
ink='150f24'
plum='431936'
navy='162445'
wood='6e3340'
oak='a6593a'
brass='b56d35'
gold='f1af48'
honey='ffdd79'
white='fff7de'
ivory='ffdea6'
red='c8274a'
orange='ff8124'
peach='ffb683'
mint='77f5ca'
sea='21988b'
ice='9befff'
teal='144b5a'
pink='ff7299'
lav='c4a0ff'
lilac='8f63cc'
berry='8e2256'
coral='ff563b'
sides=(-1,1)
m=Shop()

def send(name,smooth_faces=()):
    global m
    m.ship(name,smooth_faces)
    m=Shop()

def ball(x,y,z,w,h,d,c):
    m.soft(x,y,z,w,h,d,c,.95,14,9)

def line(a,b,r,c):
    m.tube(a,b,r,c,8)

def oval(x,y,z,w,h,c):
    m.oval(x,y,z,w,h,c,18,.006)

def sweep(rows,c,n=18):
    for a,b in zip(rows,rows[1:]):
        def p(v,t):
            x,y,z,w,d=v
            return x+w*cos(t),y,z+d*sin(t)
        for i in range(n):
            u,v=i*tau/n,(i+1)*tau/n
            m.face([p(a,u),p(b,u),p(b,v),p(a,v)],tint(c,.91+.101*cos(u)))

def spiral(x,y,z,r,c,sgn=1):
    m.strand([(x+sgn*r*i/30*cos(i*.44),y+r*i/30*sin(i*.44),z) for i in range(31)],r*.102,c)

def moon(x,y,z,r,c):
    def pt(j,k):
        t=pi*(.27+j*1.46/20)
        return (x+r*(cos(t)+k*.51*sin(j*pi/20)),y+r*sin(t))
    for j in range(20):
        m.poly([pt(j,0),pt(j+1,0),pt(j+1,1),pt(j,1)],z,c,.008)

def crystal(x,y,z,h,c,dx=0):
    rows=[(0,.13),(.72,.126),(1,.0003)]
    for i in range(5):
        def pt(j,k):
            a=tau*j/5
            t,r=rows[k]
            return x+h*(r*cos(a)+t*dx),y+h*t,z+h*r*sin(a)
        for k in range(2):
            m.face([pt(i,k),pt(i,k+1),pt(i+1,k+1),pt(i+1,k)],tint(c,[.63,.85,1.06,.8,.54][i]+k*.31))


silver='aab5e0'
pearl='e7fbff'
aubergine='45245a'
jade='3adfa4'
violet='8747c7'
rune='e34d79'
lime='cbfd4b'
ruby='911c47'
sun='ffcd51'
def hoop(x,y,z,r,t,c,n=28):
    # Continuous goldsmith's wire, with a hexagonal section.
    def pt(i,j):
        u=i*tau/n
        v=j*pi/3
        return x+cos(u)*(r+t*cos(v)),y+sin(u)*(r+t*cos(v)),z+t*sin(v)
    for i in range(n):
        for j in range(6):
            m.face([pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)],tint(c,.91+.14*sin(i*tau/n)))

def coin(x,y,z,r,d,c):
    m.tube((x,y,z-d),(x,y,z),r,c,28)

def gem(x,y,z,r,c):
    for j in range(8):
        def q(i):
            t=i*pi/4
            return x+r*sin(t),y+r*cos(t),z
        m.face([q(j),q(j+1),(x-r*.22,y+r*.26,z+r*.61)],tint(c,.68+.36*cos(j*.785)))
    m.star(x-r*.24,y+r*.27,z+r*.63,r*.33,white)

def heart(x,y,z,r,c):
    m.poly([(x+a*r,y+b*r) for a,b in [(-1,.18),(-.93,.62),(-.64,.84),(-.3,.84),(0,.51),(.3,.84),(.64,.84),(.93,.62),(1,.18),(.83,-.22),(0,-1),(-.83,-.22)]],z,c,r*.24)

def loop(name,top,x=0):
    line((x,top-.056,0),(0,.358,0),.038,brass)
    hoop(0,.408,0,.063,.022,gold,18)
    m.star(-.041,.453,.026,.031,white)
    send(name)

def eyes(dx,y,z,r):
    for s in sides:
        oval(s*dx,y,z,r,r*1.28,ink)
        oval(s*dx-.26*r,y+.46*r,z+.009,.27*r,.31*r,white)

def charms():
    # Hammered tin wings with scalloped edges, a heart and little fangs.
    for s in sides:
        pts=[(.061,.036),(.171,.218),(.378,.261),(.514,.179),(.44,.113),(.386,-.042),(.316,-.014),(.246,-.126),(.178,-.105),(.116,-.22)]
        m.poly([(s*x,y) for x,y in pts],.047,ink,.117)
        for j in range(3):
            q=[(.142,.088),(.485,.182),(.39,-.018),(.326,.026),(.243,-.089),(.168,-.08),(.105,-.16)]
            m.poly([(s*x,y) for x,y in [q[0],q[2*j+1],q[2*j+2]]],.064,[violet,lav,berry][j],.019)
        m.strand([(s*x,y,.072) for x,y in pts[:4]],.017,silver)
        m.poly([(s*.039,.169),(s*.156,.31),(s*.133,.044)],.1,navy,.088)
        m.poly([(s*.093,.161),(s*.132,.247),(s*.121,.116)],.11,pink)
    ball(0,-.121,0,.246,.345,.211,navy)
    ball(0,.055,.056,.359,.27,.254,aubergine)
    heart(0,-.165,.122,.087,rune)
    eyes(.079,.057,.185,.041)
    for s in sides:m.poly([(s*.018,-.011),(s*.062,-.008),(s*.041,-.065)],.184,white)
    loop('tin_bat',.177)
    # Key with a heart-shaped bow, carved teeth and garnet.
    line((0,-.44,0),(0,.028,0),.054,gold)
    line((-.02,-.398,.05),(-.02,.023,.05),.012,honey)
    for y in [-.37,-.257]:
        m.box(.098,y,0,.188,.063,.088,brass)
        m.box(.159,y,.012,.083,.082,.089,gold)
    for y in [-.117,-.051]:m.disc(0,y,0,.079,.036,honey)
    for s in sides:
        hoop(s*.105,.163,0,.121,.038,gold)
        line((s*.18,.077,0),(0,-.039,0),.033,gold)
    hoop(0,.263,0,.081,.027,honey)
    heart(0,.141,.062,.121,ruby)
    gem(0,.144,.092,.065,pink)
    loop('skeleton_key',.323)
    # Bent velvet hat.
    ball(0,-.212,0,.94,.152,.574,navy)
    m.ring(0,-.206,0,.464,.287,.019,gold,1)
    sweep([(0,-.197,0,.336,.253),(-.048,.109,0,.212,.151),(.042,.317,0,.107,.094),(.221,.273,0,.067,.061),(.319,.142,0,.004,.005)],violet)
    sweep([(0,-.16,0,.339,.258),(-.029,-.014,0,.287,.219)],plum)
    m.frame(0,-.081,.259,.22,.158,.039,.033,orange)
    for x,y,z in [(-.123,.087,.166),(.06,.214,.137),(.304,.094,.082)]:m.star(x,y,z,.071,honey)
    loop('witch_hat',.331)
    m.pumpkin(0,-.373,0,.41)
    for s in sides:m.strand([(s*.063,.193,.319),(s*.158,.244,.329),(s*.24,.216,.306)],.016,plum)
    loop('mini_pumpkin',.309)
    # Silver moon with an independently linked star.
    for j in range(32):
        def cres(i,t):
            u=i*pi/32
            return .04+.411*cos(.29*pi+1.42*u)+.3*t*sin(u),-.037+.411*sin(.29*pi+1.42*u)
        m.poly([cres(j,0),cres(j+1,0),cres(j+1,1),cres(j,1)],.067,silver,.132)
        for a,c in [(0,white),(1,ice)]:
            line((*cres(j,a),.07),(*cres(j+1,a),.07),.014,c)
    for j in range(3): hoop(.218,.251-j*.059,.008,.034,.012,gold,10)
    m.star(.219,-.054,.082,.175,gold)
    gem(.219,-.054,.091,.076,honey)
    for j in range(3):m.star(-.242,.107-j*.141,.101,.043,white)
    loop('crescent_moon',.344)
    ball(0,.021,0,.682,.68,.674,'367dd6')
    for i in range(3):
        pts=[]
        for j in range(18):
            x=(j-8.5)*.034
            y=.024+.092*sin(j*.321+i*.94)
            pts.append((x,y,sqrt(.34**2-x*x-(y-.021)**2)))
        m.strand(pts,.015,[mint,ice,lav][i])
    for x,y,r in [(-.137,.188,.072),(.132,.041,.056),(.074,-.12,.031)]:m.star(x,y,.333,r,white)
    m.lathe(0,0,[(-.423,.297,navy),(-.376,.308,gold),(-.296,.181,aubergine),(-.211,.284,brass),(-.181,.291,honey)])
    gem(0,-.264,.279,.075,pink)
    loop('crystal_ball',.342)

    # Porcelain bell and a felt ghost have deliberately different silhouettes.
    ball(0,.053,0,.57,.574,.544,pearl)
    sweep([(0,-.282,0,.396,.331),(0,-.167,0,.304,.269),(0,.056,0,.287,.277)],pearl)
    m.ring(0,-.277,0,.395,.332,.029,gold,1)
    m.dot(0,-.339,0,.098,gold)
    eyes(.121,.044,.263,.046)
    oval(0,-.057,.298,.033,.049,navy)
    for s in sides:oval(s*.19,-.051,.228,.048,.026,pink)
    m.star(-.168,.202,.193,.062,white)
    loop('ghost_bell',.293)
    coin(0,-.045,.046,.419,.117,brass)
    hoop(0,-.045,.056,.377,.038,gold)
    coin(0,-.045,.064,.341,.017,aubergine)
    for j in range(16):
        a=j*pi/8
        m.dot(.376*cos(a),-.045+.376*sin(a),.091,.019,honey)
    for s in sides:
        m.poly([(s*.257,.207),(s*.225,-.123),(s*.024,.083)],.136,ink,.059)
        m.poly([(s*.218,.141),(s*.191,.013),(s*.11,.074)],.144,pink)
    ball(0,-.071,.118,.533,.401,.141,ink)
    for s in sides:
        oval(s*.112,-.066,.198,.074,.061,mint)
        oval(s*.112,-.064,.207,.019,.06,ink)
        for j in range(2):line((s*.154,-.147,.199),(s*.297,-.12-j*.055,.185),.007,ivory)
    heart(0,-.116,.21,.037,pink)
    m.star(0,.064,.202,.053,gold)
    loop('black_cat_coin',.333)
    # Glass vial with four fireflies.
    m.lathe(0,0,[(-.413,.187,navy),(-.371,.254,sea),(.105,.248,teal),(.216,.125,sea),(.264,.161,mint),(.303,.117,brass),(.35,.12,oak),(.355,0,honey)])
    for y in [-.372,.202]:m.ring(0,y,0,.25 if y<0 else .159,.25 if y<0 else .159,.024,gold,1)
    line((-.209,-.261,.145),(-.209,.065,.145),.016,ice)
    for x,y in [(-.106,-.21),(.107,-.277),(-.054,.036),(.11,-.061)]:
        for s in sides:oval(x+s*.045,y+.037,.264,.031,.037,mint)
        m.dot(x,y,.268,.041,lime)
        m.star(x,y,.321,.039,honey)
    loop('firefly_vial',.339)
    ball(0,.002,0,.683,.669,.414,'edc9eb')
    for j in range(3):ball((j-1)*.204,-.237,.014,.259,.286,.323,'efcfec')
    for s in sides:
        ball(s*.335,-.106,0,.218,.146,.187,lav)
        oval(s*.206,-.075,.178,.061,.033,pink)
        for j in range(3):m.box(s*.204+j*.023-.026,-.074,.192,.01,.034,.009,ivory)
    eyes(.127,.014,.205,.044)
    m.strand([(-.043,-.051,.216),(0,-.078,.22),(.043,-.051,.216)],.011,plum)
    heart(.192,.215,.165,.12,red)
    m.star(.202,.238,.177,.046,white)
    loop('ghost_plush',.31)
    m.soft(0,-.052,0,.643,.769,.186,violet,.19)
    m.box(.023,-.051,.099,.519,.701,.026,aubergine)
    m.frame(.015,-.051,.126,.538,.681,.021,.028,gold)
    for s in sides:
        for t in sides:m.star(s*.191,.239*t-.053,.154,.055,honey)
    m.box(-.271,-.053,.119,.074,.706,.07,berry)
    for y in [-.319,.207]:m.box(-.276,y,.161,.11,.052,.022,gold)
    m.poly([(-.134,-.035),(.024,.186),(.181,-.035),(.024,-.263)],.157,gold,.017)
    gem(.023,-.041,.174,.116,lav)
    loop('spellbook_locket',.311)
    pts=[(-.327,-.35),(-.378,-.243),(-.095,.294),(0,.346),(.099,.294),(.378,-.243),(.327,-.35)]
    m.poly(pts,.038,gold,.112)
    m.poly([(-.276,-.307),(-.33,-.24),(-.27,-.134),(.27,-.134),(.33,-.24),(.276,-.307)],.057,sun)
    m.poly([(-.27,-.134),(-.142,.104),(.142,.104),(.27,-.134)],.057,orange)
    m.poly([(-.142,.104),(-.053,.267),(0,.292),(.053,.267),(.142,.104)],.057,white)
    eyes(.097,-.064,.072,.032)
    m.star(-.228,-.207,.073,.061,white)
    loop('candycorn_pin',.312)
    for s in sides:ball(.117*s,-.069,0,.526,.647,.574,red)
    ball(0,.128,0,.779,.251,.567,lime)
    for x,h in [(-.272,.135),(-.112,.241),(.09,.103),(.224,.195)]:
        z=.29-.75*x*x
        line((x,.112,z),(x,.099-h,z),.043,lime)
        m.dot(x,.093-h,z,.047,lime)
    line((0,.184,0),(.036,.351,0),.037,wood)
    m.leaf(.021,.25,.021,.24,.125,.061,.094,sea)
    m.star(-.191,-.163,.297,.068,white)
    loop('poison_apple',.32)
    for s in sides:
        sweep([(s*.111,-.403,.087,.006,.003),(s*.19,-.176,.046,.077,.072),(s*.214,.115,0,.129,.119)],pearl)
        m.disc(.214*s,.13,0,.139,.088,brass)
        m.disc(.214*s,.073,0,.147,.033,gold)
    m.soft(0,.19,0,.764,.192,.25,ruby,.41)
    heart(0,.16,.159,.19,red)
    gem(0,.161,.182,.092,pink)
    loop('vampire_fang',.277)
    hoop(0,-.044,0,.398,.032,silver)
    for j in range(8):
        def wp(u,r):
            return (r*sin(u*pi/4),-.044+r*cos(u*pi/4),.027)
        line(wp(j,0),wp(j,.398),.013,ice)
        for r in [.153,.278,.38]:m.strand([wp(j,r),wp(j+.5,r*.807),wp(j+1,r)],.013,silver)
        m.dot(*wp(j,.272),.025,white)
    gem(0,-.044,.044,.087,pink)
    loop('web_filigree',.343)
    ball(0,-.097,0,.733,.548,.549,navy)
    for s in sides:
        m.dot(s*.214,-.351,0,.076,brass)
        hoop(s*.353,.047,0,.083,.032,gold)
    m.ring(0,.071,0,.349,.244,.045,silver,1)
    ball(0,.117,0,.629,.139,.426,jade)
    for x,y,r in [(-.136,.177,.087),(.052,.295,.061),(.164,.187,.041),(-.039,.124,.066)]:
        m.dot(x,y,0,r,lime)
        m.star(x-.023,y+.021,r,.026,white)
    moon(-.012,-.126,.291,.138,gold)
    m.star(.034,-.132,.32,.072,ice)
    loop('mini_cauldron',.135)
    ball(0,.024,0,.765,.635,.443,violet)
    m.soft(0,-.245,0,.458,.294,.271,lav,.42)
    for s in sides:
        oval(s*.163,.006,.214,.134,.132,ink)
        m.star(s*.163,.011,.23,.113,lime)
        m.poly([(s*.03,-.081),(s*.073,-.151),(0,-.151)],.203,navy)
    for j in range(-1,2):m.box(.108*j,-.319,.141,.023,.132,.019,plum)
    m.star(-.192,.223,.191,.072,ice)
    loop('neon_skull',.316)
    for s in sides:
        for j in range(2):
            pts=[(.022,.09),(.359,.322),(.507,.295),(.476,.084),(.289,-.049),(.081,-.073)] if not j else [(.034,.012),(.277,-.056),(.391,-.234),(.269,-.353),(.112,-.283)]
            m.poly([(s*x,y) for x,y in pts],.06,brass,.134)
            m.poly([(s*x*.907,y*.855) for x,y in pts],.075,orange if j else sun,.013)
            x,y=s*(.207 if j else .299),(-.179 if j else .126)
            r=.068 if j else .093
            oval(x,y,.086,r,r,plum)
            gem(x,y,.098,r*.72,lav)
        m.strand([(0,.109,.042),(s*.083,.287,.04),(s*.165,.337,.033)],.017,gold)
        m.dot(s*.165,.339,.033,.027,honey)
    ball(0,-.042,.098,.133,.483,.117,plum)
    gem(0,.036,.178,.072,white)
    loop('amber_moth',.17)
    # A velvet foot with a wire loop for the windowsill and shelves.
    m.lathe(0,0,[(0,.327,ink),(.038,.372,brass),(.087,.353,plum),(.108,.357,gold),(.139,.324,berry),(.139,0,plum)],24)
    m.strand([(0,.135,-.148),(0,1.157,-.148),(0,1.195,-.104),(0,1.195,.027),(0,1.146,.05)],.018,gold)
    m.star(0,.067,.369,.051,honey)
    send('mount')

def curve(pts,n=4):
    # Interpolate control rings, keeping the endpoints.
    path=[pts[0]]+pts+[pts[-1]]
    for i in range(len(pts)-1):
        for j in range(n):
            t=j/n
            yield tuple(b+.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*b-3*c+d-a))) for a,b,c,d in zip(*path[i:i+4]))
    yield pts[-1]

def sweep_path(points,c,n=12):
    from mathutils import Vector
    rings=[]
    samples=list(curve(points,3))
    for i,p in enumerate(samples):
        v=Vector(p[:3])
        tangent=Vector(samples[min(i+1,len(samples)-1)][:3])-Vector(samples[max(i-1,0)][:3])
        t=tangent.normalized()
        u=t.cross(Vector((0,0,1)) if not rings else axis).normalized()
        axis=u.cross(t).normalized()
        rings.append([v+u*cos(tau*k/n)*p[3]+axis*sin(tau*k/n)*p[4] for k in range(n)])
    for a,b in zip(rings,rings[1:]):
        for j in range(n):m.face([a[j-1],b[j-1],b[j],a[j]],tint(c,.91-.109*cos(tau*j/n)))

    return rings

def pearl_guardian_body(glaze):
    # A single loft from the neck to the waist. The last shared ring branches
    # at each armpit into a torso quadrant and an upper arm semicircle.
    waist=[(.058,1.116,0,.182,.149),(.05,1.278,0,.203,.165),(.012,1.397,0,.152,.135),
           (-.013,1.548,.023,.193,.163),(-.016,1.615,.04,.207,.151)]
    sweep(list(curve(waist)),glaze,32)
    for side in sides:
        arm=[(-.016+side*.267,1.615,.04,.060,.060),
             (-.014+side*.281,1.514,.092,.053,.055),
             (-.012+side*.286,1.443,.148,.049,.051),
             (-.009+side*.283,1.422,.201,.050,.052),
             (-.004+side*.237,1.463,.326,.056,.054),
             (side*.184,1.515,.422,.043,.044),
             (side*.139,1.546,.473,.037,.038)]
        # Use horizontal rings at the join, then transport the section down
        # the elbow into the forearm, ending inside the bracelet.
        from mathutils import Vector
        rows=list(curve(arm,3))
        for face in (-1,1):
            def stitch(a,b):
                for j in range(len(a)-1):
                    quad=[a[j],a[j+1],b[j+1],b[j]]
                    m.face(quad if side*face>0 else quad[::-1],tint(glaze,.91+.101*side*min(1,abs(a[j][0]+.016)/.207)))
            seam=[(-.016+side*.207*sin(i*pi/16),1.615,.04+face*.151*cos(i*pi/16)) for i in range(9)]
            seam += [(-.016+side*(.267-.06*cos(i*pi/8)),1.615,.04+face*.06*sin(i*pi/8)) for i in range(1,9)]
            prev=seam
            for x,y,z,w,depth,blend in [
                (-.017,1.642,.031,.325,.147,.56),(-.018,1.675,.024,.319,.137,.17),
                (-.019,1.705,.017,.307,.124,0),(-.020,1.732,.014,.285,.113,0),
                (-.021,1.751,.011,.245,.105,0),(-.023,1.771,.009,.165,.098,0),
                (-.025,1.803,.011,.100,.087,0),(-.026,1.84,.015,.085,.081,0),
                (-.026,1.929,.022,.085,.084,0)]:
                ring=[]
                for i,p in enumerate(seam):
                    t=pi*i/32
                    ring.append((p[0]*blend+(x+side*w*sin(t))*(1-blend),y,
                                 p[2]*blend+(z+face*depth*cos(t))*(1-blend)))
                stitch(prev,ring)
                prev=ring
            prev=seam[8:]
            axis=Vector((side,0,0))
            for i,row in enumerate(rows[1:],1):
                tangent=(Vector(rows[min(i+1,len(rows)-1)][:3])-Vector(rows[i-1][:3])).normalized()
                axis=(axis-tangent*axis.dot(tangent)).normalized()
                normal=tangent.cross(axis)*side
                ring=[Vector(row[:3])-axis*row[3]*cos(j*pi/8)+normal*face*row[4]*sin(j*pi/8) for j in range(9)]
                stitch(ring,prev)
                prev=ring

def siren():
    # Sea-glass and gilt, with a folded fluke and a pearl cradled in the palms.
    glaze='b1e3df'
    celadon='78bcbf'
    patina='23718a'
    dark='13445c'
    blue='34658f'
    foam='6cd9d8'
    m.lathe(0,0,[(0,.553,navy),(.067,.58,dark),(.104,.562,gold),(.145,.498,teal),(.307,.484,patina),(.342,.528,gold),(.393,.499,dark),(.42,.425,foam),(.422,.001,sea)],32)
    for j in range(24):
        t=j*pi/12
        def pt(r,h,a):return (r*sin(a),h,r*cos(a))
        m.face([pt(.5,.302,t),pt(.505,.221,t+.099),pt(.508,.154,t),pt(.505,.221,t-.099)],celadon if j%3 else gold)
        m.dot(*pt(.509,.226,t),.022,white if j%3==0 else dark)
    # A sinuous coil bears the weight of the upper body.
    tail=sweep_path([(-.49,.848,.079,.063,.061),(-.451,.57,.036,.114,.124),(-.21,.524,.053,.145,.154),
                (.154,.591,.12,.18,.164),(.302,.826,.089,.196,.19),(.207,1.082,0,.226,.207),
                (.062,1.214,-.013,.243,.193),(.049,1.338,0,.159,.144)],patina,22)
    # Scallops follow the curved skin on both sides of the tail.
    for j in range(2,len(tail)-2):
        for k in range(j%2,22,2):
            p=tail[j][k]
            q=tail[j][(k+2)%22]
            center=sum(tail[j],p*0)/22
            tip=tail[j-1][(k+1)%22]
            def lift(v):return v+(v-center).normalized()*.005
            m.face([lift(p),lift(tip),lift(q),lift(tail[j][(k+1)%22])], [sea,patina,blue,patina][(j+k)%4])
            m.strand([lift(p),lift(tip),lift(q)],.004,foam if j%4 else gold)
    for s in sides:
        # Ribbed translucent-looking tail fins.
        for i in range(8):
            def rib(j):
                u=j/8
                return list(curve([(-.49,.769,.067),(-.49+s*(.044+.112*u),.962,.135),(-.47+s*(.08+.219*u),1.223-.241*u,.074),(-.45+s*(.19+.162*u),1.426-.347*u**.6,.073-.116*u)]))
            p,q=rib(i),rib(i+1)
            for j in range(1,len(p)):m.face([p[j-1],p[j],q[j],q[j-1]],foam if i%2 else celadon)
            if i%3==0:m.strand(p,.009,gold if i==0 else patina)
    start=len(m.faces)
    pearl_guardian_body(glaze)
    body=range(start,len(m.faces))
    sweep([(.053,1.159,.004,.248,.211),(.05,1.294,.005,.222,.185),(.046,1.332,.002,.205,.17)],dark)
    for y,r in [(1.297,.218),(1.332,.205)]:m.ring(.047,y,0,r,.178,.013,gold,1)
    gem(.047,1.284,.202,.072,honey)
    for s in sides:
        # Inlaid scallop cuirass and pearl collar.
        for i in range(7):
            t=i/6
            pt=(s*(.029+.191*t)-.013,1.671+.072*sin(pi*t),.174-.081*t)
            line((-.015,1.488,.188),pt,.029,patina if i%2 else sea)
            m.dot(*pt,.025,gold)
        for i in range(7):
            t=i/6
            m.dot(-.018+s*.147*t,1.699+.066*t*t,.162-.093*t,.016,white)
        line((s*.171,1.528,.437),(s*.146,1.543,.467),.054,gold)
        ball(s*.086,1.566,.522,.164,.079,.107,glaze)
        for j in range(4):
            line((s*.106,1.56,.481+.025*j),(s*(.011+.006*j),1.579,.514+j*.026),.015,glaze)
        # A cascade of carved locks with raised gilt edges.
        for j in range(5):
            x=s*(.161+.038*j)-.026
            d=-.276+j*.074
            hair=[(-.018,2.291,-.084,.148,.125),(x,2.114,d,.111,.118),(x+s*.047,1.887,d-.036,.083,.088),
                  (x+s*(.077+.022*j),1.633,d-.086,.103,.096),(x+s*(.174+.008*j),1.419+j*.046,d-.048,.069,.062),
                  (x+s*.253,1.52+.048*j,d+.005,.036,.042),(x+s*.193,1.612+.046*j,d,.002,.002)]
            sweep_path(hair,[blue,dark,sea,patina,foam][j],10)
            if j in (2,4):m.strand(list(curve([(a,b,c+r) for a,b,c,w,r in hair[1:]],3)),.009,gold)
    # Face cut with a pointed jaw, closed lids and decorative ear fins.
    ball(-.026,2.152,-.067,.654,.619,.576,dark)
    sweep([(-.026,1.84,.149,.016,.022),(-.026,1.899,.102,.151,.126),(-.026,2.012,.046,.241,.211),
           (-.026,2.164,.035,.27,.232),(-.026,2.287,.012,.237,.207),(-.026,2.373,-.015,.136,.146)],glaze,32)
    for s in sides:
        for j in range(4):
            line((-.026+s*.213,2.026,0),(-.026+s*(.352+.017*j),1.996+.078*j,.02),.025,foam)
        x=-.026+s*.249
        m.dot(x,1.995,.073,.035,gold)
        m.dot(x,1.904,.077,.041,white)
        line((x,1.988,.08),(x,1.906,.08),.009,gold)
        m.strand([(-.026+s*u,2.057+y,z) for u,y,z in [(.045,0,.268),(.086,-.023,.26),(.132,-.026,.246),(.17,-.009,.216),(.207,.031,.196)]],.012,dark)
        line((-.026+s*.147,2.04,.239),(-.026+s*.191,2.037,.231),.009,dark)
        m.strand([(-.026+s*.063,2.131,.269),(-.026+s*.128,2.161,.249),(-.026+s*.171,2.143,.23)],.01,patina)
        for j in range(3):
            sweep_path([(-.019,2.349,.118,.087,.085),(-.026+s*.108,2.295+j*.026,.208-j*.039,.084,.071),
                (-.026+s*(.256+j*.023),2.176,.155-j*.037,.057,.076),(-.026+s*(.246+j*.047),1.971,.121,.029,.041),
                (-.026+s*(.211+j*.053),1.872,.172,.005,.006)], [patina,sea,blue][j],10)
    m.face([(-.026,2.077,.264),(-.051,1.996,.253),(-.026,1.986,.292)],celadon)
    m.face([(-.026,2.077,.264),(-.026,1.986,.292),(.001,1.996,.253)],pearl)
    m.strand([(-.086,1.945,.239),(-.024,1.931,.243),(.026,1.945,.239)],.009,patina)
    for j in range(-3,4):
        t=j*.372
        x=-.026+.268*sin(t)
        z=.239*cos(t)+.021
        line((x,2.254,z),(x+j*.027,2.616-abs(j)*.063,z-.048),.018,gold)
        m.dot(x+j*.027,2.616-abs(j)*.063,z-.048,.028,white)
    m.strand([(-.026+.291*sin(j*.166),2.212+.119*abs(sin(j*.166)),.046+.244*cos(j*.166)) for j in range(-9,10)],.014,gold)
    gem(-.026,2.246,.298,.067,honey)
    for j in range(13):
        t=tau*j/13
        x,z=.345*cos(t),.345*sin(t)
        m.leaf(x,.365,z,.156*cos(t),.208+.115*sin(3*t),.141*sin(t),.057,sea if j%2 else gold)
    send("siren",body)
    ball(0,0,0,.184,.184,.184,ice)
    m.star(-.034,.039,.087,.027,white)
    send("pearl")

def dipnet():
    # The viewmodel points along -Z. The pouch hangs below the bronze hoop.
    for z1,z2,r,c in [(.688,.083,.027,wood),(.087,-.091,.021,teal),(-.092,-.317,.015,oak),(-.29,-.36,.025,brass)]:
        line((0,0,z1),(0,0,z2),r,c)
    for j in range(17):
        z=.322-.027*j
        line((0,0,z),(0,0,z-.01),.028,gold if j%4==0 else sea)
    for j in range(6):
        z=-.106-j*.043
        line((0,0,z),(0,0,z-.009),.017,brass)
    def pt(i,y=0,r=1):
        a=tau*i/24
        return (.221*sin(a)*r,y+.024*(1-cos(a)),.259*r*cos(a)-.599)
    for j in range(24):
        for y,r,c in [(0,.013,gold),(.01,.009,sea),(-.012,.006,navy)]:
            for a in [j,j+.5]:line(pt(a,y),pt(a+.5,y),r,c)
        m.strand([pt(j,-.021,.94),pt(j,.015,.93),pt(j,.021,1.066),pt(j,-.017,1.06),pt(j,-.021,.94)],.004,ivory)
        if not j%3:m.dot(*pt(j,.021),.011,ice)
    for s in sides:
        m.strand([(0,0,-.26),(s*.025,.021,-.314),(s*.113,.012,-.364),(s*.166,.012,-.426)],.009,brass)
        for j in range(4):
            line((0,.008,-.272),(s*(j+1)*.013,.008,-.346+j*.006),.009,sea)
    m.dot(0,.016,-.297,.024,honey)
    m.dot(0,.026,-.292,.018,mint)
    send('dipnet')
    # Adjacent, alternating half-step knots make a real open diamond weave.
    for j in range(8):
        def knot(i,k):
            t=k/8
            x,y,z=pt(i+(k%2)*.5,0,1-.93*t**1.74)
            return x+.025*t,y-.015-.309*t,z-.078*t
        for i in range(24):
            for q in [0,1 if j%2 else -1]:
                line(knot(i,j),knot(i+q,j+1),.0023 if j<6 else .0018,'7fc3bb')
    m.dot(.025,-.304,-.677,.023,brass)
    send('weave')

def entrance():
    # The existing striped door and progress plaque sit inside this autumn bower.
    for s in sides:
        x=s*.843
        for j in range(5):
            pts=[(x+.072*cos(t*.34+j*2.51),.07+t*.092,.076+.078*sin(t*.34+j*2.51)) for t in range(27)]
            m.strand(pts,.042 if j==0 else .024,wood if j%2 else oak)
        for j in range(24):
            y=.318+j*.093
            x=s*(.834+.047*sin(y*8))
            m.leaf(x,y,.15,s*rnd(.086,.244),rnd(-.186,.092),rnd(.026,.136),rnd(.053,.088),pick([ruby,orange,brass,berry]))
            if j%4==0:
                m.dot(x,y,.231,.039,sun)
                m.dot(x+s*.055,y+.04,.246,.023,honey)
        m.strand([(s*.849,2.054,.128),(s*.964,2.433,.172),(s*1.18,2.486,.184),(s*1.233,2.394,.203)],.034,brass)
        m.curl(s*1.1,2.369,.17,.124,s,gold)
        x=s*1.201
        line((x,2.014,.245),(x,2.447,.206),.013,gold)
        m.pumpkin(x,1.777,.247,.184)
        m.disc(x,1.764,.25,.143,.045,brass)
        m.dot(x,1.695,.25,.053,honey)
        m.bat(s*1.045,2.712,.129,.173)
        m.bat(s*1.269,2.885,.121,.096,plum)
        for j in range(6):
            a=j*pi/3
            m.leaf(s*1.019,.04,.235,.331*cos(a),.147+.121*sin(a),.173*sin(a),.084,pick([berry,orange,brass]))
        for j in range(19):
            x=s*rnd(.654,1.41)
            z=rnd(.19,.698)
            m.leaf(x,.019,z,rnd(-.124,.134),.018,rnd(.031,.142),.054,pick([red,orange,gold]))
    m.pumpkin(-1.015,.025,.289,.292)
    m.pumpkin(-1.299,.034,.464,.148)
    m.pumpkin(1.289,.041,.391,.165)
    for j in range(17):
        x=(j-8)*.117
        m.leaf(x,2.563,.191,x*.172,.092*cos(x*4),.08,.065,pick([berry,orange,brass]))
        m.dot(x,2.575+.04*sin(j*1.6),.302,.033,honey if j%2 else orange)
    # Wrapped bonbons and a little gilded bat above the marquee.
    m.bat(0,2.538,.349,.284)
    for s in sides:
        x=s*.618
        for t in sides:
            m.poly([(x,2.554),(x+t*.177,2.627),(x+t*.172,2.485)],.322,orange,.047)
        ball(x,2.56,.336,.19,.16,.15,red)
        spiral(x,2.561,.42,.073,ivory)
    send('harvest')

if __name__ == "__main__":
    charms()
    siren()
    dipnet()
    entrance()
