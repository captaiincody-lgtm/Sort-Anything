"""Three walk-in shops. Blender 3.6 --background --factory-startup -P art_pipeline/cave_shops.py
+Z points out of each cave. Keep the mouth and counter in sync with CaveShop.gd.
"""
from math import pi,tau,sin,cos,sqrt
from random import Random
from pathlib import Path
import sys,bpy
sys.path.insert(0,str(Path(__file__).parent))
import hallows as kit
from hallows import Shop,ROOT,tint
kit.OUT=ROOT/'assets/models/cave_shops'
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

def send(name):
    global m
    m.ship(name)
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

def pop(x,y,z,r,c,stem):
    center=y+stem
    line((x,y,z),(x,center-r*.9,z),.016,ivory)
    m.tube((x,center,z-.033),(x,center,z+.033),r,c,24)
    m.oval(x,center,z+.038,r*.94,r*.94,c,24,.006)
    spiral(x,center,z+.046,r*.81,white)
    m.star(x-r*.46,center+r*.55,z+.064,r*.182,honey)

def branch(x,y,z,h,c):
    for j in range(3):
        mid=(x+(j-1)*h*.3,y+h*.38,z+rnd(-.05,.05))
        line((x,y,z),mid,h*.062,c)
        for s in sides:
            p=(mid[0]+s*h*.15,y+h*rnd(.56,.78),mid[2])
            line(mid,p,h*.046,c)
            q=(p[0],p[1]+h*.16,p[2])
            line(p,q,h*.039,c)
            m.dot(*q,h*.047,peach)

def shell(x,y,z,r,c):
    for j in range(-4,5):
        t=j*.32
        a=(x+r*sin(t),y+r*cos(t),z)
        b=(x+r*.86*sin(t+.26),y+r*.86*cos(t+.26),z)
        m.face([(x,y,z+.13*r),a,b],tint(c,.73 if j%2 else 1.))
        line((x,y,z+.132*r),a,r*.052,ivory)
    m.dot(x,y,z+.16*r,.213*r,white)

def rock(x,y,z,w,h,d,c):
    # Split every band into uneven facets so the silhouette changes at each ledge.
    def row(k,r):
        return [(x+w*r*rnd(.78,1.13)*cos(t*.897+k*.2),y+h*(k+rnd(-.07,.07)),z+d*r*rnd(.83,1.1)*sin(t*.897+k*.2)) for t in range(7)]
    rings=[row(-.56,.22),row(-.31,.91),row(.18,1.),row(.48,.51),[(x,y+.58*h,z)]*7]
    for j,(a,b) in enumerate(zip(rings,rings[1:])):
        for i in range(7):
            m.face([a[i-1],a[i],b[i-1]],tint(c,rnd(.56,.88)+.115*j))
            if j<3:m.face([a[i],b[i],b[i-1]],tint(c,rnd(.63,.94)+.107*j))

def cavern():
    # Cut stone vault and outcroppings. Floor at zero, stand starts at -2.30.
    rows=[]
    for i,(z,r,h) in enumerate([(.035,1.87,3.31),(-.53,1.94,3.55),(-1.39,2.38,3.84),(-2.6,2.53,3.99),(-3.7,2.41,3.96),(-4.76,2.2,3.68)]):
        row=[]
        for j in range(19):
            t=j*pi/18
            x=r*(1 if j<=9 else -1)*abs(cos(t))**.59
            y=h*sin(t)**.72-.08
            row.append((x+rnd(-.08,.08),y+rnd(-.09,.09),z+rnd(-.04,.04)))
        rows.append(row)
    for a,b in zip(rows,rows[1:]):
        for j in range(18):
            for tri in [[a[j],b[j],a[j+1]],[a[j+1],b[j],b[j+1]]]:
                m.face(tri,tint(stone,rnd(.52,1.04)))
    m.box(0,1.9,-4.77,5.6,4.2,.15,tint(stone,.52))
    m.box(0,-.054,-2.52,5.2,.1,5.1,tint(stone,.76))
    for j in range(9):
        for i in range(-4,5):
            x=i*.55+j%2*.258
            m.soft(x,.001,-.35-j*.55,.542,.018,.54,tint(stone,rnd(.91,1.22)),.22,8,4)
    for s in sides:
        # The inner lip overlaps the cut corners of the room wall.
        m.poly([(s*2.,3.41),(s*2.,.01),(s*1.67,.01),(s*1.54,1.98),(s*1.16,2.66),(0,3.02),(0,3.41)],.06,stone,.45)
        for i in range(5):
            rock(s*(1.86-.055*i),.23+.53*i,.094,.418,.89,.368,tint(stone,rnd(.92,1.24)))
        for j in range(5):
            rock(s*(1.49-j*.34),2.73+.49*sin(j*.52),.09,.469,.815,.346,stone)
        for j in range(7):
            rock(s*(2.07+.17*sin(j*.522)),.42,-j*.68-.295,.507,rnd(1.1,1.8),.64,stone)
            crystal(s*rnd(1.32,1.82),3.15,-.7-j*.55,-rnd(.32,.79),tint(stone,1.49),s*.14)
        for j in range(3):
            x=s*(1.59+j*.108)
            z=.32+cos(j*2)*.13
            rock(x,.119,z,.34,.39,.273,stone)
            if k==0:
                if j==1:m.pumpkin(x,.24,z+.09,.254)
                elif j==0:pop(x,.2,z,.205,red,.626)
            if k==1: crystal(x,.16,z,[.62,1.24,.91][j],[ice,lilac,mint][j],s*(j-1)*.25)
            if k==2:
                if j==1:branch(x,.21,z,.91,coral)
                else:shell(x,.23,z+.17,.248,pink)
        for j in range(6):
            x=s*rnd(1.59,1.87)
            z=-.37-j*.58
            if k==0:
                if j%2:m.pumpkin(x,.547,z,.258)
                else:
                    color=pick([mint,red,pink])
                    if j<4:pop(x,.42,z,.194,color,.821+j*.125)
            elif k==1:
                for u in [-1,0,1]:crystal(x+u*.11,.26,z,rnd(.72,1.61),pick([ice,lilac,mint]),u*.18)
            else:
                branch(x,.489,z,rnd(.63,1.1),pick([coral,pink,orange]))
                for t in range(6):m.leaf(x,.51,z,rnd(-.38,.38),rnd(.52,1.31),rnd(-.21,.21),.104,pick([sea,teal,mint]))
        for j in range(8):
            m.leaf(s*1.73,2.27,.39,rnd(-.304,.31),rnd(-.478,.48),rnd(-.09,.079),.097,leaf)
    # Plush runner with inset border and a track of glints leading in.
    for j,(w,c) in enumerate([(2.28,ink),(2.23,trim),(2.14,shade),(1.996,trim),(1.974,cloth)]):
        m.box(0,.014+.002*j,-1.267,w,.003,2.563,c)
    for i in range(7):
        for s in sides:
            x=s*.897
            z=-.164-i*.341
            m.face([(x,.025,z-.118),(x+.057,.025,z),(x,.025,z+.118),(x-.057,.025,z)],gold)
    # Hanging cut-edge sign and caged lanterns.
    for j,(w,h,c) in enumerate([(1.37,.301,ink),(1.306,.271,trim),(1.249,.232,shade)]):
        m.poly([(-w,3.02),(-w+.19,3.02+h),(w-.19,3.02+h),(w,3.02),(w-.19,3.02-h),(-w+.19,3.02-h)],.448+j*.026,c,.094)
    for s in sides:
        line((s*.93,3.205,.434),(s*.93,3.522,.157),.018,brass)
        m.star(s*1.08,3.02,.51,.086,honey)
        x=s*1.59
        line((x,2.51,.13),(x,2.51,.55),.033,brass)
        line((x,2.51,.55),(x,2.26,.55),.018,gold)
        m.lathe(x,.55,[(1.83,.01,ink),(1.92,.148,brass),(1.96,.144,gold),(2.19,.14,light),(2.22,.166,trim),(2.343,.02,shade)],8)
        for j in range(4):
            xx=x+.138*sin(j*pi/2)
            zz=.55+.138*cos(j*pi/2)
            line((xx,1.95,zz),(xx,2.19,zz),.011,brass)
        for j in range(6):
            t=j/5
            x1=s*(1.31+t*.461)
            y=2.794+.207*t-.163*sin(t*pi)
            m.dot(x1,y,.42,.048,light if j%2 else trim)

def bottle(x,y,z,h,c):
    m.lathe(x,z,[(y+a*h,r*h,col) for a,r,col in [(0,.185,ink),(.07,.255,shade),(.42,.274,c),(.59,.246,c),(.72,.102,c),(.81,.1,ice),(.85,.146,gold),(.89,.089,gold),(1,.106,oak),(1.004,.001,brass)]],10)
    m.star(x,y+.38*h,z+.28*h,.109*h,white)
    oval(x-.143*h,y+.516*h,z+.229*h,.048*h,.083*h,white)

def sweetjar(x,y,z,h,c):
    m.lathe(x,z,[(y+a*h,r*h,col) for a,r,col in [(0,.243,ink),(.068,.272,brass),(.725,.27,c),(.818,.174,ivory),(.867,.226,gold),(.931,.11,wood),(.94,.03,brass)]],14)
    m.dot(x,y+h*.953,z,.088*h,honey)
    for i in range(10):
        u=sin(i*2.14)*.174*h
        m.dot(x+u,y+h*(.13+i*.059),z+sqrt((.256*h)**2-u*u),h*.068,pick([mint,white,pink,honey]))
    line((x-.235*h,y+h*.33,z+h*.15),(x-.235*h,y+h*.65,z+h*.15),.016*h,ivory)

def coins(x,y,z,n):
    for i in range(n):
        m.disc(x,y+.014+.03*i,z,.087,.028,brass if i%2 else gold,12)
    m.disc(x,y+.03*n,z,.072,.009,honey,12)

def stall():
    # Stepped plinth, doors, signature crest, rounded worktop.
    m.box(0,.486,-2.73,3.49,.964,.71,shade)
    for y,w,h,d,c in [(.067,3.55,.12,.807,ink),(.15,3.5,.051,.794,gold),(.849,3.52,.056,.785,trim),(.907,3.565,.074,.836,oak),(.96,3.63,.046,.864,gold),(.993,3.687,.062,.902,wood)]:
        m.soft(0,y,-2.73,w,h,d,c,.14,16,4)
    m.box(0,1.03,-2.73,2.65,.012,.748,cloth)
    for x in [-1.348,-.676,0,.676,1.348]:
        m.frame(x,.5,-2.346,.63,.598,.056,.032,brass)
        m.frame(x,.5,-2.309,.542,.522,.014,.014,trim)
        if k==0:m.bat(x,.508,-2.289,.233,orange)
        if k==1:
            moon(x,.5,-2.283,.18,honey)
            m.star(x+.064,.51,-2.26,.094,mint)
        if k==2:shell(x,.41,-2.306,.187,peach)
    # Shadowed back bar stocked with the keeper's wares.
    for s in sides:
        x=s*1.36
        m.box(x,1.47,-4.39,1.09,2.83,.164,shade)
        for u in sides:m.box(x+u*.534,1.518,-4.24,.066,2.74,.31,wood)
        for j in range(4):
            y=.61+j*.558
            m.box(x,y,-4.21,1.139,.066,.398,oak)
            m.box(x,y,-4.003,1.147,.022,.026,gold)
            for i in range(4):
                bx=x+(i-1.5)*.252
                c=pick([pink,sea,orange,lilac,red])
                if k==0:sweetjar(bx,y+.04,-4.18,rnd(.286,.448),c)
                if k==1:
                    if (j+i)%3:bottle(bx,y+.04,-4.18,rnd(.296,.466),c)
                    else:m.book(bx,y+.034,-4.162,.187,.414,.242,berry)
                if k==2:
                    if j%2:shell(bx,y+.091,-4.119,.132,coral)
                    else:
                        m.disc(bx,y+.19,-4.19,.109,.308,teal,12)
                        m.disc(bx,y+.351,-4.19,.115,.036,gold,12)
                        oval(bx,y+.193,-4.075,.075,.078,c)
                        m.star(bx,y+.19,-4.061,.052,honey)
        x=s*1.503
        line((x,.15,-2.899),(x,2.864,-2.899),.089,wood)
        for y in [1.121,1.23,2.369,2.57]:m.disc(x,y,-2.899,.114,.059,gold)
        for j in range(6):
            y=1.312+j*.162
            m.dot(x,y,-2.81,.033,light)
        # Lampions suspended at the edges of the counter.
        x=s*1.142
        line((x,2.76,-2.64),(x,2.277,-2.64),.013,brass)
        ball(x,2.191,-2.64,.238,.261,.238,light)
        for y in [2.074,2.312]:m.disc(x,y,-2.64,.083,.05,brass)
        m.dot(x,2.,-2.64,.039,gold)
        x=s*1.27
        if k==0:
            sweetjar(x,1.035,-2.54,.511,berry)
            m.pumpkin(x-s*.333,1.038,-2.599,.175)
            # Leave a clear silhouette between the two swirls, even at low resolution.
            pop(s*.899,1.029,-2.858,.152,red,.555)
            pop(s*1.273,1.029,-2.858,.157,mint,.773)
        if k==1:
            for j in range(3):bottle(s*(.902+j*.251),1.041,-2.519,[.41,.308,.535][j],[pink,sea,lilac][j])
            for j in range(3):m.taper(s*(.938+j*.139),1.036,-2.91,rnd(.448,.684),brass)
        if k==2:
            for j in range(4): coins(s*(.864+j*.153),1.042,-2.5+rnd(-.123,.066),rng.randint(3,10))
            shell(x,1.148,-2.831,.313,pink)
            m.dot(x,1.176,-2.729,.113,ice)
    # The roof silhouettes differ even viewed from the opposite end of the room.
    if k==0:
        for j in range(13):
            x=(j-6)*.268
            c=red if j%2 else orange
            for a,b in zip([(-3.88,3.19),(-2.857,2.923),(-2.51,2.731)],[(-2.857,2.923),(-2.51,2.731),(-2.328,2.692)]):
                m.face([(x-.134,a[1],a[0]),(x+.134,a[1],a[0]),(x+.134,b[1],b[0]),(x-.134,b[1],b[0])],c)
            oval(x,2.661,-2.32,.137,.151,c)
            m.star(x,2.609,-2.301,.052,honey)
        line((-1.79,2.711,-2.314),(1.79,2.711,-2.314),.031,gold)
        m.bat(0,2.766,-2.231,.338)
        m.pumpkin(0,1.31,-4.13,.712)
    if k==1:
        for s in sides:
            for j in range(6):
                x=s*(1.664-j*.309)
                m.strand([(x,3.26,-3.),(x,2.897+.15*cos(j*1.14),-2.824),(s*1.621,1.74,-2.859)],.098,berry if j%2 else plum)
                m.star(x,2.923+.15*cos(j*1.14),-2.712,.063,honey)
        moon(0,2.61,-4.01,.549,gold)
    if k==2:
        for j in range(9):
            m.box(0,2.62+.075*j,-2.72-j*.142,3.53,.074,.148,wood if j%2 else oak)
        for i in range(2):
            pts=[(-1.627+j*.1356,2.679-(.19+.171*i)*abs(sin(j*pi/12)),-2.573) for j in range(25)]
            m.strand(pts,.018,ivory)
            for j in range(1,25,2):m.dot(*pts[j],.051,ice if j%4==1 else gold)
        for j in range(10):
            t=j*pi/5
            line((0,1.903,-4.24),(.875*sin(t),1.903+.875*cos(t),-4.24),.041,oak)
        m.strand([(.645*sin(j*pi/15),1.903+.645*cos(j*pi/15),-4.24) for j in range(31)],.065,brass)
    # Brass bell.
    m.disc(.622,1.075,-2.483,.131,.072,ink)
    ball(.622,1.112,-2.483,.249,.163,.249,gold)
    m.dot(.622,1.214,-2.483,.034,honey)
    send(tag+'_cave')


def patch():
    # Nine soft lobes, carved cheeks, broken grin and a crooked undertaker's hat.
    for i in range(9):
        t=i*tau/9
        ball(.285*sin(t),0,.258*cos(t),.482,.823,.449,orange if i%2==0 else 'ee5d1a')
    for s in sides:
        oval(s*.309,-.079,.406,.079,.036,'c13531')
        m.strand([(s*.092,.144,.475),(s*.159,.198,.478),(s*.254,.181,.463)],.02,plum)
    m.poly([(-.277,-.104),(-.084,-.141),(0,-.127),(.115,-.148),(.29,-.087),(.175,-.202),(.046,-.237),(-.078,-.224),(-.196,-.185)],.469,ink,.063)
    for x,y in [(-.162,-.129),(.039,-.161),(.163,-.129)]:
        m.poly([(x-.029,y+.01),(x+.029,y+.01),(x+.015,y-.046),(x-.023,y-.052)],.477,honey)
    m.poly([(-.039,-.065),(0,.002),(.038,-.065)],.489,plum)
    m.disc(-.077,.337,0,.442,.054,ink)
    sweep([(-.077,.35,0,.278,.259),(-.128,.645,0,.313,.284),(-.128,.655,0,0,0)],plum)
    m.disc(-.128,.64,0,.321,.04,ink)
    m.disc(-.093,.425,0,.29,.109,red)
    m.frame(-.084,.419,.299,.172,.128,.023,.025,gold)
    m.leaf(-.242,.396,.217,-.285,.124,.069,.101,sea)
    m.leaf(-.224,.4,.222,-.207,.308,.052,.069,mint)
    m.bat(.18,.486,.253,.171)
    send('patch_head')
    for s in sides:
        oval(s*.193,0,.462,.106,.123,ink)
        oval(s*.193,-.009,.472,.065,.079,honey)
        oval(s*.193,0,.483,.039,.062,plum)
        m.star(s*.193-.025,.039,.493,.033,white)
    send('patch_eyes')

def vesper():
    hair='9d79be'
    silk='e9c9ff'
    # Pointed ears with pendant stars, a shaped jaw and scalloped fringe.
    ball(0,.002,-.153,.934,.869,.638,hair)
    sweep([(0,-.391,.117,.013,.017),(0,-.346,.085,.166,.138),(0,-.212,.046,.31,.246),
           (0,-.084,.041,.365,.29),(0,.162,.039,.377,.306),(0,.338,.02,.282,.257)],'ffc39c',32)
    for s in sides:
        m.poly([(s*.316,.057),(s*.58,.158),(s*.45,-.066),(s*.309,-.138)],.056,peach,.095)
        m.poly([(s*.344,.015),(s*.531,.108),(s*.407,-.063)],.066,'e57267')
        line((s*.473,.021,.126),(s*.473,-.146,.126),.01,gold)
        m.star(s*.473,-.164,.132,.057,honey)
        for j in range(3):
            x=s*(.341+.056*j)
            z=.167-.152*j
            sweep([(s*.38,.26,z-.021,.12,.136),(x,.043,z,.069,.113),(x*1.03,-.237,z,.079,.094),
                   (x*1.19,-.394+j*.03,z,.068,.093),(x*.93,-.531+j*.031,z+.033,.004,.007)],silk if j==0 else hair,12)
        for j in range(3):
            x=s*(.048+j*.105)
            sweep([(x*.83,.309,.216,.112,.116),(x,.17,.271-j*.027,.095,.121),
                   (x*1.19,.061+.039*sin(2*j)+j*.017,.313-j*.017,.003,.003)],silk if j!=1 else 'c49ddf',12)
        oval(s*.235,-.114,.284,.059,.024,'ef8280')
        m.strand([(s*.069,.065,.349),(s*.17,.104,.336),(s*.224,.091,.32)],.011,plum)
        # Wire-rim spectacles.
        m.strand([(s*.159+.142*cos(i*pi/14),-.037+.124*sin(i*pi/14),.383) for i in range(29)],.009,brass)
        line((s*.296,-.03,.38),(s*.389,.005,.134),.008,gold)
    line((-.023,-.032,.378),(.023,-.032,.378),.009,brass)
    m.strand([(-.06,-.206,.31),(-.019,-.224,.309),(.034,-.221,.31),(.077,-.197,.307)],.01,berry)
    m.poly([(-.022,-.104),(0,-.052),(.015,-.116)],.342,'e49376')
    # Asymmetric velvet hat with gold piping and a moon pin.
    m.disc(0,.267,0,.728,.053,navy,32)
    m.ring(0,.264,0,.729,.729,.012,gold,1)
    sweep([(0,.269,0,.513,.482),(.036,.52,0,.333,.347),(.152,.748,0,.205,.21),(.333,.852,.04,.081,.094),(.501,.761,.07,.004,.004)],'352053',28)
    sweep([(0,.305,0,.51,.489),(.018,.405,0,.457,.428)],sea)
    for i in range(9):
        x=(i-4)*.092
        m.star(x,.35,sqrt(.49**2-x*x),.032,honey)
    moon(-.235,.442,.47,.126,honey)
    m.star(-.192,.454,.496,.059,mint)
    m.dot(.507,.741,.079,.047,gold)
    for j in range(3):crystal(-.375,.326,.193,.164+.064*j,[ice,mint,lav][j],-.93+j*.36)
    send('vesper_head')
    for s in sides:
        x=.155*s
        oval(x,0,.322,.098,.081,white)
        oval(x,0,.33,.067,.081,teal)
        oval(x,-.01,.34,.053,.063,sea)
        oval(x,.017,.35,.036,.061,ink)
        m.star(x-.023,.033,.361,.029,white)
        m.dot(x+.021,-.035,.368,.011,mint)
        m.poly([(s*.054,.012),(s*.091,.079),(s*.215,.092),(s*.294,.117),(s*.238,.035),(s*.193,.062),(s*.122,.066)],.361,ink)
    send('vesper_eyes')

def clink():
    # A hermit crab with a turban shell, a captain's cap and one gold monocle.
    ball(.19,-.032,-.269,1.081,1.049,.878,'2bb4ae')
    for s in sides:
        for j in range(4):
            x=s*(.259+j*.061)
            m.dot(.196+x,.16-j*.117,-.011,.089,sea)
    spiral(.406,.031,.166,.314,honey)
    ball(0,-.097,.169,.952,.601,.645,coral)
    ball(0,-.186,.207,.804,.372,.591,orange)
    for s in sides:
        line((s*.176,.018,.212),(s*.244,.203,.245),.094,coral)
        ball(s*.23,.167,.228,.345,.354,.333,coral)
        for j in range(3):m.dot(s*(.259+j*.044),-.083+.021*(j%2),.441-j*.014,.016,ivory)
        m.strand([(s*.373,.063,.112),(s*.469,.347,.13),(s*.585,.419,.11)],.015,peach)
        m.dot(s*.59,.42,.109,.031,coral)
    m.strand([(-.116,-.103,.501),(-.078,-.141,.508),(-.035,-.14,.507),(0,-.113,.509),(.054,-.142,.508),(.112,-.112,.501)],.014,plum)
    m.strand([(.23+.167*cos(i*pi/15),.157+.161*sin(i*pi/15),.495) for i in range(31)],.014,gold)
    m.strand([(.389,.168,.484),(.441,-.034,.43),(.433,-.17,.372),(.356,-.223,.349)],.011,honey)
    m.disc(-.044,.348,.183,.326,.069,navy)
    ball(-.052,.433,.131,.817,.279,.637,ivory)
    m.disc(-.043,.401,.194,.336,.087,navy)
    m.disc(-.043,.369,.194,.337,.014,gold)
    shell(-.052,.415,.539,.102,gold)
    send('clink_head')
    for s in sides:
        x=s*.23
        oval(x,0,.402,.137,.147,white)
        oval(x-s*.019,0,.412,.092,.116,navy)
        oval(x-s*.019,.014,.421,.068,.093,ink)
        m.star(x-.042,.052,.433,.037,white)
        m.dot(x+.027,-.032,.437,.016,ice)
    send('clink_eyes')

def keeper():
    # Sleeves and pincers pivot independently at the shoulder.
    sweep([(0,.68,0,.396,.314),(0,1.21,0,.293,.24),(0,1.389,0,.209,.168)],shade)
    for s in sides:
        m.poly([(s*.28,1.286),(0,1.102),(0,1.26),(s*.234,1.354)],.288,trim,.121)
        for j in range(4):
            if k==0:ball(s*(.058+j*.069),1.249+.014*j,.296,.148,.155,.122,ivory)
        if k==2:
            for j in range(3):line((s*.226,1.137,.077),(s*(.476+.062*j),.994,.158+j*.119),.051,coral)
    if k==0:
        m.bat(0,1.142,.329,.216)
        for i in range(9):m.box((i-4)*.056,1.028,.244,.034,.184,.036,red)
    elif k==1:
        m.bat(0,1.146,.314,.253)
        m.dot(0,1.14,.345,.063,mint)
    else:
        m.strand([(-.252,1.212,.284),(0,1.112,.333),(.252,1.212,.284)],.022,honey)
        m.dot(0,1.096,.36,.067,gold)
    send(tag+'_body')
    for s in sides:
        if k==2:
            line((0,0,0),(s*.31,-.04,.274),.073,coral)
            line((s*.313,-.04,.276),(s*.38,.02,.39),.08,red)
            ball(s*.38,-.004,.39,.381,.291,.231,coral)
            for a in sides:
                sweep([(s*.38+a*.081,.029,.405,.109,.106),(s*.38+a*.129,.15,.413,.071,.086),
                       (s*.38+a*.067,.30,.456,.005,.005)],orange if a==s else coral,12)
            for j in range(3):m.dot(s*(.321+j*.047),.019+.019*j,.5,.015,peach)
        else:
            line((0,0,0),(s*.156,-.102,.154),.119,shade)
            ball(s*.146,-.083,.137,.298,.288,.277,cloth)
            line((s*.156,-.092,.174),(s*.179,.027,.384),.093,shade)
            line((s*.169,-.017,.316),(s*.184,.022,.36),.102,gold)
            glove=ivory if k==0 else peach
            ball(s*.18,.072,.416,.162,.156,.116,glove)
            for i in range(4):
                x=s*(.122+.038*i)
                line((x,.088,.414),(x+s*(i-1.4)*.013,.18-.014*abs(i-1.44),.426),.021,glove)
                m.dot(x+s*(i-1.4)*.013,.18-.014*abs(i-1.44),.426,.021,glove)
            line((s*.155,.053,.423),(s*.072,.117,.45),.029,glove)
        send(tag+('_left' if s<0 else '_right'))
    [patch,vesper,clink][k]()


for k,(tag,stone,shade,cloth,trim,light,leaf) in enumerate([
    ('patch','593552',plum,'a92b48',orange,honey,'8cb446'),
    ('vesper','433963',navy,'493073',lav,mint,sea),
    ('clink','28516c','142f41','176471',gold,ice,mint)
]):
    cavern()
    stall()
    keeper()


# The two panelled rooms need new cutouts in their low wainscot as well.
kit.walls('patch_trim',14.4,[(-3.84,1.82),(0,.85)])
for y,h,d,c in [(.097,.186,.15,plum),(.201,.041,.099,brass),(.631,.791,.078,wood),
                (1.024,.071,.127,brass),(1.098,.064,.153,plum),(4.085,.035,.057,brass),
                (4.177,.089,.111,wood),(4.263,.048,.123,gold),(4.387,.166,.161,plum)]:
    for a,b in ([(-8.297,-6.42),(-2.78,8.297)] if y<2 else [(-8.297,8.297)]):
        m.box((a+b)/2,y,d*.5,b-a,h,d,c)
for j in range(22):
    x=(j-10.5)*.749
    if abs(x+4.6)>2.01:
        m.frame(x,.609,.097,.682,.613,.024,.029,brass)
        m.star(x,.609,.113,.113,gold)
    m.star(x,3.871,.061,.07,honey)
send('vesper_trim')
for s in sides:
    for t in sides:m.leg(s*.284,t*.19,.611,.054)
m.box(0,.592,0,.68,.16,.46,plum)
m.drawer(0,.597,.253,.578,.132)
m.soft(0,.706,0,.769,.068,.562,wood,.25)
m.box(0,.694,0,.743,.014,.564,gold)
m.taper(-.262,.741,-.129,.236)
send('side_table')
