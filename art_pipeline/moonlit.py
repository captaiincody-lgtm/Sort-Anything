"""The Moonlit Apothecary. Blender 3.6 --background --factory-startup -P art_pipeline/moonlit.py
The room faces +Z, Y up. The wizard's hands and face are articulated in Godot.
"""
from math import pi,tau,sin,cos,sqrt
from random import Random
from pathlib import Path
import sys,bpy
sys.path.insert(0,str(Path(__file__).parent))
import hallows as kit
from hallows import Shop, ROOT, tint
kit.OUT=ROOT/'assets/models/moonlit'
kit.OUT.mkdir(exist_ok=True)
rng=Random(8942)
pick=rng.choice
rnd=rng.uniform
black='130f22'
ink='241630'
navy='182547'
violet='543082'
plum='572451'
lilac='b493ed'
berry='a12958'
red='dd3c48'
velvet='741936'
orange='ff7426'
gold='e8a545'
amber='ffbb48'
spark='fff9ad'
brass='a86238'
bronze='794035'
wood='643042'
oak='87453e'
nut='442032'
dark='30182b'
teal='175362'
jade='23817d'
sea='59debb'
ice='99f8ff'
white='fff6cf'
silver='b2a8cb'
smoke='837aa6'
pale='ffc788'
skin='df8560'
shadow='b54541'
pages='e5b780'
colors=[berry,navy,violet,velvet,teal,jade,wood]
m=Shop()

def ship(id):
    global m
    m.ship(id)
    m=Shop()

def oval(x,y,z,w,h,c):
    m.oval(x,y,z,w,h,c,18,.004)

def ball(x,y,z,w,h,d,c):
    m.soft(x,y,z,w,h,d,c,.93,14,9)

def rod(a,b,r,c):
    m.tube(a,b,r,c,8)

def sweep(rings,c,n=14,lit=None):
    # Elliptical sections for swept locks, coat tails and the hat's bent tip.
    for j,(a,b) in enumerate(zip(rings,rings[1:])):
        def pt(p,t):
            x,y,z,w,d=p
            return (x+w*cos(t),y,z+d*sin(t))
        for i in range(n):
            u,v=i*tau/n,(i+1)*tau/n
            col=lit if lit and i%5==2 else tint(c,.885+.112*sin(u))
            m.face([pt(a,u),pt(b,u),pt(b,v),pt(a,v)],col)

def crescent(x,y,z,r,c):
    for j in range(18):
        def moon(t,k):
            a=pi*.31+pi*1.38*t/18
            return (x+r*(cos(a)+k*.49*sin(pi*t/18)),y+r*sin(a))
        m.poly([moon(j,0),moon(j+1,0),moon(j+1,1),moon(j,1)],z,c,.008)

def wizard():
    # A flared velvet overcoat over a wine-coloured waistcoat.
    m.lathe(0,0,[(.097,.339,black),(.125,.357,gold),(.158,.345,ink),(.56,.219,violet),
                 (.692,.222,navy),(.833,.237,plum),(1.076,.281,violet),(1.149,.164,ink),(1.16,.001,ink)],24)
    m.disc(0,.1,0,.334,.014,black)
    for s in [-1,1]:
        for j in range(5):
            a=.36+j*.56
            def edge(t,y,r):
                return (s*r*sin(t),y,r*cos(t))
            m.face([edge(a,1.09,.294),edge(a+.57,1.09,.294),edge(a+.57,.166,.416),edge(a,.166,.416)],plum if j%2 else ink)
            rod(edge(a,.164,.417),edge(a+.57,.164,.417),.014,gold)
            if not j: rod(edge(a,1.09,.297),edge(a,.166,.417),.013,gold)
        for j in range(5):
            m.star(s*.221,.264+.17*j,.36-.018*j,.034 if j%2 else .022,amber)
        m.poly([(s*.068,1.03),(s*.32,.888),(s*.411,1.372),(s*.18,1.261)],-.058,velvet,.165)
        rod((s*.411,1.372,-.058),(s*.18,1.261,-.058),.021,gold)
        rod((s*.411,1.372,-.058),(s*.32,.888,-.058),.013,gold)
        ball(.235*s,1.043,.015,.261,.171,.349,berry)
        m.ring(.229*s,1.027,0,.15,.195,.016,gold,1)
    for s in [-1,1]:
        # Gold fastenings, layered lapels and a pair of flared coat tails.
        m.poly([(s*.112,.19),(s*.247,.08),(s*.354,.169),(s*.24,.841),(s*.129,.993)],.264,ink,.064)
        rod((s*.247,.085,.274),(s*.349,.174,.274),.014,brass)
        for j in range(4):
            y=.274+j*.085
            m.star(s*(.287-j*.012),y,.279,.026,gold)
        m.poly([(s*.087,.742),(s*.24,1.086),(s*.267,.966),(s*.19,.917),(s*.218,.891)],.347,violet,.034)
        rod((s*.092,.746,.352),(s*.235,1.068,.352),.008,amber)
        for j in range(4):
            m.dot(s*.185,.768+j*.05,.363,.012,gold)
        oval(s*.174,.705,.342,.041,.051,brass)
        rod((s*.182,.708,.358),(s*.151,.554,.377),.007,brass)
    m.poly([(-.153,.166),(.153,.166),(.087,.805),(-.087,.805)],.359,velvet,.075)
    for j in range(4):m.dot(0,.338+j*.108,.373,.021,gold)
    m.box(0,.681,.384,.201,.084,.03,ink)
    m.frame(0,.681,.409,.118,.099,.017,.016,gold)
    m.star(0,.682,.427,.033,sea)
    m.ring(0,1.1,0,.225,.202,.054,red,1)
    ship('regent')
    m.soft(0,.08,.128,.197,.15,.35,black,.57)
    m.box(0,.108,.293,.101,.054,.025,gold)
    ship('boot')

    # Face, swept ears, unruly sideburns and a long hooked nose.
    ball(0,.004,0,.525,.499,.465,skin)
    for s in [-1,1]:
        m.poly([(s*.207,.056),(s*.371,.127),(s*.289,-.06),(s*.22,-.099)],.024,skin,.082)
        m.poly([(s*.25,.032),(s*.342,.096),(s*.28,-.04)],.03,shadow)
        m.ring(s*.293,-.063,.032,.036,.008,.008,gold,1)
        ball(s*.296,-.11,.042,.031,.054,.032,amber)
        ball(s*.131,-.056,.151,.175,.093,.137,'ed8660')
        for j in range(3):
            x=s*(.21+j*.016)
            z=.131-j*.077
            sweep([(x,.174,z,.063,.063),(x,.061,z,.052,.048),(x,-.071,z,.037,.046),
                   (x+.055*s,-.153,z,.006,.003)],silver if j==0 else smoke,9,white)
        oval(.107*s,.019,.227,.092,.071,ink)
    ball(0,.057,-.126,.56,.418,.326,smoke)
    sweep([(0,.097,.204,.032,.025),(0,-.015,.252,.046,.056),(0,-.069,.291,.061,.063),
           (0,-.107,.326,.032,.039),(0,-.123,.332,.009,.007)],'f28a63',14)
    oval(-.015,-.069,.354,.014,.007,pale)
    ship('head')
    oval(0,0,0,.065,.045,amber)
    oval(0,-.002,.004,.047,.034,spark)
    oval(.004,0,.009,.012,.031,ink)
    m.star(-.019,.013,.012,.014,white)
    ship('eye')
    m.poly([(-.084,-.017),(.094,.027),(.147,.104),(.063,.082),(-.096,.011)],.0,smoke,.031)
    m.poly([(-.09,.002),(.062,.081),(.149,.12),(.071,.044)],.004,white,.01)
    ship('brow')
    for i in range(7):
        x=(i-3)*.053
        depth=.216-.065*abs(i-3)/3
        sweep([(x,-.092,depth,.068,.059),(x,-.193,depth+.046,.059,.071),
               (x*.91,-.294+.032*abs(i-3),depth+.093,.041,.051),
               (x*.7+.061,-.492+.077*abs(i-3),depth+.118,.003,.004)],silver,10,white)
    ship('beard')
    for s in [-1,1]:
        sweep([(.036*s,-.083,.262,.042,.046),(.103*s,-.098,.299,.087,.04),(.159*s,-.13,.291,.073,.041),
               (.215*s,-.074,.261,.048,.036),(.246*s,-.022,.232,.022,.023),(.234*s,.006,.236,.002,.003)],white,10,silver)
    ship('whiskers')
    oval(0,0,0,.085,.056,ink)
    m.poly([(-.074,.027),(.079,.026),(.038,-.004),(-.051,.001)],.006,white)
    oval(0,-.028,.007,.046,.011,red)
    ship('laugh')
    # Ragged gold-stitched hat, folded over and pinned with a moon.
    m.lathe(0,0,[(.155,.19,ink),(.138,.443,ink),(.153,.473,violet),(.177,.466,gold),(.198,.296,violet),(.211,.104,plum)],32)
    sweep([(0,.179,0,.329,.316),(0,.296,0,.256,.245),(-.054,.476,0,.182,.169),(.006,.572,0,.119,.11),
           (.185,.609,-.004,.076,.075),(.311,.506,.022,.042,.049),(.332,.421,.034,.001,.001)],violet,20,'613896')
    m.lathe(0,0,[(.186,.334,ink),(.201,.334,gold),(.278,.281,berry),(.29,.279,gold)],28)
    for j in range(12):
        t=j*tau/12
        m.dot(.307*sin(t),.234,.307*cos(t),.015,pale)
    oval(0,.251,.332,.092,.09,ink)
    crescent(0,.25,.339,.076,amber)
    m.star(.027,.249,.352,.043,sea)
    for x,y,z in [(-.15,.383,.214),(.05,.345,.237),(-.06,.471,.179),(.098,.557,.113)]:
        m.star(x,y,z,.038,spark)
    for j in range(18):
        t=(j+.5)*pi/18
        m.box(.405*cos(t),.19,.404*sin(t),.017,.014,.014,amber)
    for j in range(2):
        x=.243+j*.058
        m.poly([(x,.185),(x+.016,.388),(x+.177,.51-j*.103),(x+.118,.298)],.083,teal if j==0 else jade,.023)
        rod((x,.205,.104),(x+.153,.465-j*.093,.104),.008,gold)
    ship('hat')
    rod((0,0,0),(0,-.086,0),.006,gold)
    ball(0,-.118,0,.092,.092,.092,gold)
    m.ring(0,-.132,0,.052,.051,.008,brass,1)
    ship('bell')
    m.lathe(0,0,[(0,.092,ink),(.085,.106,plum),(.205,.106,violet),(.319,.153,violet),(.335,.157,gold),
                 (.381,.163,velvet),(.394,.17,gold),(.396,.001,ink)])
    for i in range(8):
        t=i*tau/8
        m.dot(.159*cos(t),.356,.159*sin(t),.015,amber)
    ship('sleeve')
    ball(0,0,0,.168,.161,.119,skin)
    for j in range(4):
        x=(j-1.5)*.039
        ball(x,.003,.052,.046,.124,.066,skin)
    ball(-.057,.055,.089,.084,.062,.05,pale)
    ship('grip')
    ball(0,0,0,.161,.151,.089,skin)
    for j in range(4):
        x=(j-1.5)*.039
        y=.16-.036*abs(j-1)
        rod((x,.028,0),(x*1.53,y,-.012),.021,skin)
        rod((x*1.53,y,-.012),(x*1.49,y+.016,.029),.018,pale)
        ball(x*1.49,y+.016,.029,.038,.04,.04,pale)
    rod((-.053,.004,0),(-.112,.063,.028),.028,skin)
    m.star(0,0,.051,.04,velvet)
    m.ring(.031,.087,0,.023,.03,.007,gold,1)
    ship('palm')
    m.lathe(0,0,[(-.925,.001,ink),(-.876,.041,gold),(-.594,.026,wood),(.32,.031,wood),(.376,.061,gold),(.445,.084,ink),(.46,.091,gold)])
    for j in range(6):m.disc(0,.175+j*.029,0,.037,.014,brass,10)
    for s in [-1,1]:
        sweep([(0,.424,0,.066,.067),(s*.132,.532,0,.04,.049),(s*.179,.686,0,.031,.038),
               (s*.104,.781,0,.007,.009)],gold,9)
    ship('staff')
    sweep([(0,-.165,0,.001,.001),(0,-.019,0,.097,.088),(0,.074,0,.071,.072),(0,.178,0,.002,.002)],sea,7,ice)
    m.star(0,.012,.09,.047,white)
    ship('stone')
def arch(x,y,z,r,h,c,thick=.04):
    for s in [-1,1]:
        points=[(x+s*r*(1-u*u),y+h*(u*.86+u*u*.14),z) for u in [k/12 for k in range(13)]]
        m.strand(points,thick,c)

def window():
    # Lancet with leaded radial glass and a potion flask at its heart.
    for j in range(20):
        def edge(i):
            t=i/20
            return .944*(1-t*t),1.016+t*1.592
        a,b=edge(j)
        c,d=edge(j+1)
        m.poly([(-a,b),(a,b),(c,d),(-c,d)],.002,ink,.049)
    m.box(0,-.122,0,1.89,2.3,.082,ink)
    for j in range(24):
        t=tau*j/24
        def pt(a,r):
            return (r*sin(a),.737+r*cos(a))
        for k,(r,h) in enumerate([(.03,.364),(.39,.592),(.62,.779)]):
            m.poly([pt(t+.015,r),pt(t+.24,r),pt(t+.24,h),pt(t+.015,h)],.064,
                   [['235061','296d83'],['7783f6','7555bb'],['f17393','47dcca','256faf','e2a248']][k][j%(4 if k==2 else 2)])
    for s in [-1,1]:
        for j in range(3):
            x=s*(.159+j*.295)
            for k in range(4):
                y=-.196-k*.267
                m.poly([(x-.133,y),(x,y+.13),(x+.133,y),(x,y-.13)],.059,pick(['2fc2ba','666fc4','ac70b2','ae456d']))
            rod((x,-1.142,.063),(x,-.102,.063),.01,gold)
        m.box(.94*s,-.103,.112,.115,2.304,.171,brass)
        m.box(.853*s,-.096,.117,.033,2.28,.108,gold)
        m.box(.977*s,-.153,.136,.085,2.186,.223,wood)
        m.star(.623*s,1.432,.078,.131,amber)
        m.star(.32*s,1.719,.071,.121,ice)
    for r,h,c,w in [(.978,1.72,wood,.081),(.921,1.623,gold,.031),(.861,1.511,brass,.037)]:arch(0,1.018,.149,r,h,c,w)
    crescent(0,1.909,.08,.235,amber)
    m.star(.07,1.929,.096,.117,spark)
    oval(0,.654,.082,.317,.303,ink)
    oval(0,.654,.09,.275,.266,ice)
    oval(0,.629,.104,.232,.206,teal)
    m.box(0,.987,.117,.216,.309,.02,ice)
    m.box(0,1.105,.137,.264,.063,.04,gold)
    m.star(0,.619,.141,.163,spark)
    for j in range(3):
        m.box(0,-1.297+.058*j,.113,2.231-.07*j,.061,.436-.061*j,[nut,brass,oak][j])
    ship('window')

def interiors():
    for side in [-1,1]:
        x=side*1.166
        m.box(x,1.27,0,.09,2.54,.529,nut)
        for d in [-1,1]:
            z=d*.265
            m.box(x,1.315,z,.106,2.396,.09,wood)
            m.box(x,1.315,z*1.166,.027,2.201,.018,brass)
            for y in [.106,.765,1.353,1.955,2.425]:
                m.box(x,y,z,.15,.082,.133,brass)
                m.box(x,y+.035,z,.166,.017,.138,gold)
            ball(x,2.604,z,.108,.206,.106,brass)
        for y in [.465,1.105,1.705,2.246]:
            m.box(x+side*.05,y,0,.033,.37,.35,wood)
            m.box(x+side*.072,y,0,.025,.284,.254,brass)
            m.box(x+side*.087,y,0,.021,.241,.212,plum)
            m.dot(x+side*.105,y,0,.04,gold)
    for j,y in enumerate([.14,.78,1.38,1.98,2.48]):
        m.box(0,y,0,2.418,.06,.546,oak)
        for s in [-1,1]:
            m.box(0,y-.011,s*.282,2.409,.067,.036,nut)
            m.box(0,y+.012,s*.298,2.409,.013,.021,brass)
            for x in [-.84,0,.84]:
                m.box(x,y-.014,s*.31,.132,.052,.026,gold)
                m.box(x,y-.014,s*.325,.106,.032,.009,wood)
    m.box(0,.066,0,2.454,.13,.597,dark)
    for y,w,d,c in [(2.533,2.489,.659,wood),(2.575,2.474,.688,brass),(2.603,2.442,.621,nut)]:
        m.box(0,y,0,w,.045,d,c)
    for s in [-1,1]:
        m.crest(0,2.608,.285*s,.412,.317,brass)
        m.crest(0,2.61,.308*s,.35,.257,teal)
        m.star(0,2.726,.332*s,.093,gold)
    ship("shelf")
    for k in range(3):
        for j in range(7):
            m.book(-.991+j*.103,0,.008,.092,rnd(.17,.414),.223,pick(colors))
        for j in range(3):
            x=.53+j*.198
            h=rnd(.185,.364)
            m.lathe(x,0,[(0,.084,black),(.027,.09,gold),(h*.69,.09,pick(colors)),(h*.84,.048,brass),(h,.05,ink),(h+.03,.056,gold),(h+.031,.001,oak)],9)
            oval(x,h*.37,.089,.042,.047,pages)
            m.star(x,h*.374,.096,.033,ink)
        if k!=1:
            for j in range(3):m.taper(.235+.074*j,0,.073,rnd(.123,.237))
        ship('stock%d'%k)
    # Turned workbench legs, pot cupboard and a velvet-lined work surface.
    for s in [-1,1]:
        for d in [-1,1]:
            m.lathe(s*.958,d*.401,[(0,.087,nut),(.056,.106,brass),(.119,.069,oak),(.145,.094,gold),(.372,.051,wood),(.473,.085,brass),(.536,.068,nut),(.742,.088,wood)],10)
        m.box(0,.688,s*.416,2.082,.248,.121,nut)
    m.box(0,.195,0,2.014,.064,.789,wood)
    for j in range(9):m.book(-.741+.097*j,.227,.024,.088,rnd(.139,.32),.22,pick(colors))
    for j in range(3):
        x=.341+j*.215
        m.lathe(x,.083,[(.23,.07,ink),(.35,.092,teal),(.41,.069,jade),(.428,.091,gold),(.434,.02,brass)],12)
    for j in [-1,0,1]:m.drawer(j*.597,.69,.475,.569,.2,oak)
    for y,h,w,d,c in [(.809,.08,2.171,1.031,nut),(.842,.026,2.232,1.083,gold),(.866,.028,2.236,1.087,oak)]:
        m.box(0,y,0,w,h,d,c)
    m.box(0,.88,0,1.91,.003,.856,teal)
    for s in [-1,1]:
        m.box(0,.882,s*.406,1.881,.002,.012,brass)
        m.box(s*.934,.882,0,.011,.002,.806,brass)
    ship("worktable")
    for j in range(3):
        m.taper(.722+.099*j,.885,-.318,rnd(.14,.281))
    m.disc(.821,.948,.119,.072,.136,ink,12)
    m.disc(.821,1.017,.119,.074,.021,brass,12)
    rod((.82,1.,.12),(.99,1.46,.13),.009,white)
    m.poly([(.871,1.117),(.879,1.346),(1.031,1.557),(1.021,1.35)],.119,sea)
    for i in range(6):
        rod((.899+.017*i,1.215+.039*i,.13),(.982+.009*i,1.236+.048*i,.129),.005,teal)
    ship('quill')
    for y,w,h,c in [(.045,1.02,.09,dark),(.119,.974,.062,brass),(.431,.914,.616,nut),(.733,.968,.057,wood),(.78,1.011,.049,gold),(.811,.954,.018,teal)]:
        m.box(0,y,0,w,h,w,c)
    m.frame(0,.44,.471,.832,.463,.028,.037,brass)
    for s in [-1,1]:
        m.box(.452*s,.426,.456,.066,.619,.072,oak)
        m.star(s*.341,.44,.493,.075,gold)
    ship("pedestal")

def fire():
    # Mantel, recessed firebox and stone surround. Chimney rises to the cornice.
    for j in range(10):
        for k in range(3):
            m.box((k-1)*.609,2.182+.244*j,-.164,.601,.235,.51,pick([nut,wood,'493040']))
    m.box(0,.834,-.286,2.352,1.661,.206,black)
    for s in [-1,1]:
        for j in range(6):
            m.box(s*1.038,.244+j*.226,.05,.462,.215,.671,pick(['703b4d',wood,'824955']))
        for j in range(2):
            x=s*(.862+.343*j)
            m.lathe(x,.398,[(.088,.08,dark),(.204,.096,gold),(.276,.073,brass),(1.356,.068,brass),(1.449,.11,gold)],9)
        m.taper(.893*s,1.999,.074,.326)
        m.taper(1.063*s,1.999,.021,.174)
        m.taper(.721*s,1.999,.184,.229)
    for j in range(13):
        def stone(t,outer):
            a=pi*t/13
            return ((.86+.396*outer)*cos(a),1.007+(.344+.37*outer)*sin(a))
        m.poly([stone(j,0),stone(j+.97,0),stone(j+.97,1),stone(j,1)],.443,[oak,wood,bronze][j%3],.58)
    for y,w,h,c in [(.069,2.621,.138,dark),(1.666,2.487,.283,nut),(1.83,2.523,.093,brass),(1.915,2.696,.115,oak),(1.99,2.723,.043,gold)]:
        m.box(0,y,.066,w,h,.866,c)
    m.frame(0,1.712,.512,2.431,.159,.027,.018,brass)
    for j in range(13):m.star((j-6)*.172,1.71,.526,.053,gold)
    for j in range(7):
        x=(j-3)*.191
        rod((x-.142,.234,.034),(x+.116,.245,.382),.098,nut)
        oval(x+.116,.245,.387,.081,.071,orange)
        oval(x+.116,.246,.394,.054,.044,brass)
    for s in [-1,1]:
        if s<0:m.box(0,.19,.48,.96,.075,.084,ink)
        m.box(s*.635,.24,.473,.064,.481,.063,ink)
        m.dot(s*.635,.5,.475,.065,gold)
    for j in range(9):m.box((j-4)*.146,.285,.47,.019,.241,.036,ink)
    m.box(0,.359,.47,1.323,.03,.04,bronze)
    oval(0,2.787,.135,.606,.606,gold)
    oval(0,2.787,.142,.546,.546,navy)
    crescent(0,2.787,.153,.381,gold)
    m.star(.145,2.819,.169,.217,spark)
    for j in range(12):m.dot(.498*sin(tau*j/12),2.787+.498*cos(tau*j/12),.156,.027,gold)
    ship("mantel")
    for j in range(18):
        x=rnd(-.654,.654)
        h=rnd(.375,.983)*(.77 if abs(x)>.446 else 1.)
        z=rnd(.006,.25)
        sweep([(x,.223,z,.114,.084),(x-.042,.331,z,.129,.072),
               (x+.059,h*.8+.133,z,.061,.045),(x-.061,h+.182,z,.002,.001)],pick([orange,amber,red]),7)
    ship("flames")
def canopy():
    for y,h,w,c in [(4.718,.152,.243,nut),(4.635,.037,.261,brass),(4.558,.123,.194,wood),(4.503,.031,.221,gold)]:
        m.box(0,y,0,16.6,h,w,c)
    for x in [-8.066,-3.635,0,3.635,8.066]:
        m.box(x,4.537,0,.237,.411,.308,nut)
        m.box(x,4.36,0,.267,.072,.33,brass)
        for s in [-1,1]:m.star(x,4.548,.163*s,.088,gold)
    for x in [-8.137,8.137]:
        s=-1 if x>0 else 1
        for i in range(12):
            def brace(j):
                t=j/12
                return (x+s*(.077+1.606*t*t),3.072+1.465*(2*t-t*t),0)
            rod(brace(i),brace(i+1),.091,brass)
        m.box(x,3.611,0,.193,1.88,.207,wood)
    ship('truss')
    for y,w,d,c in [(.097,.186,.15,nut),(.201,.041,.099,brass),(.631,.791,.078,wood),
                    (1.024,.071,.127,brass),(1.098,.064,.153,nut),(4.085,.035,.057,brass),
                    (4.177,.089,.111,wood),(4.263,.048,.123,gold),(4.387,.166,.161,nut)]:
        m.box(0,y,d*.5,16.594,w,d,c)
    for j in range(22):
        x=(j-10.5)*.749
        m.frame(x,.609,.097,.682,.613,.024,.029,brass)
        m.star(x,.609,.113,.113,gold)
        m.star(x,3.871,.061,.07,amber)
    ship('panels')
    for j in range(8):
        x=(j-3.5)*1.617
        m.box(x,1.634,.062,1.528,3.238,.089,navy)
        for s in [-1,1]:
            m.box(x+s*.776,1.637,.118,.077,3.271,.154,wood)
            m.box(x+s*.706,1.53,.127,.022,3.01,.049,brass)
        arch(x,2.78,.178,.706,.858,gold,.026)
        arch(x,2.78,.167,.632,.757,brass,.016)
        for i in range(9):m.star(x+rnd(-.567,.567),rnd(1.329,2.963),.142,rnd(.012,.056),pale)
    m.box(0,3.194,.207,9.513,.387,.113,nut)
    m.frame(0,3.194,.269,9.41,.322,.028,.024,gold)
    for s in [-1,1]:m.star(s*4.392,3.194,.298,.154,amber)
    ship('reredos')

    rod((0,.012,0),(0,-.469,0),.019,brass)
    for y,w,c in [(-.428,.22,brass),(-.614,.447,gold),(-.673,.468,brass),(-.961,.314,gold)]:
        m.ring(0,y,0,w,w,.021,c,1)
    for j in range(8):
        a=tau*j/8
        x,z=cos(a),sin(a)
        rod((.211*x,-.428,.211*z),(.465*x,-.664,.465*z),.014,brass)
        rod((.457*x,-.656,.457*z),(.314*x,-.961,.314*z),.016,brass)
        m.taper(.458*x,-.639,.458*z,.184)
        m.dot(.313*x,-1.006,.313*z,.043,sea)
    m.lathe(0,0,[(-1.162,.004,brass),(-1.038,.094,gold),(-.876,.177,amber),(-.613,.174,spark),(-.531,.087,gold),(-.418,.024,bronze)],8)
    ship('lamp')

    for j in range(5):
        x=(j-2)*.067
        rod((0,0,0),(x,-.378,.032),.008,brass)
        for k in range(4):
            y=-.323-k*.072
            for s in [-1,1]:
                u=x*1.36
                m.poly([(u,y+.035),(u+s*.066,y-.026),(u+s*.071,y-.113),(u+s*.012,y-.061)],.053+.114*x,pick([teal,jade,'61934a','82ac68']),.038)
        for j in range(3):
            m.dot(1.38*x+.014*(-1)**j,-.594-.044*j,.033,.031,pick([berry,lilac,red]))
    m.disc(0,-.192,.019,.093,.067,wood)
    ship("herbs")


def nook():
    for s in [-1,1]:
        for d in [-1,1]:
            m.leg(s*.416,d*.337,.353,.061)
            m.disc(s*.416,.086,d*.337,.059,.061,brass)
        m.box(.476*s,1.034,-.362,.11,1.473,.15,wood)
        ball(.476*s,1.795,-.362,.154,.207,.154,gold)
        m.soft(.493*s,.562,0,.189,.576,.823,velvet,.41,12,8)
        m.soft(.497*s,.853,0,.239,.206,.91,berry,.69,12,7)
        m.curl(.493*s,.852,.463,.101,s,gold,.011)
        m.soft(.479*s,1.191,-.238,.153,.844,.376,velvet,.45,12,7)
    m.box(0,.336,0,1.056,.18,.829,wood)
    m.box(0,.397,0,1.063,.049,.844,brass)
    m.soft(0,.503,.041,.918,.218,.786,berry,.45,16,9)
    m.soft(0,1.117,-.33,.919,1.293,.224,velvet,.41,16,9)
    m.crest(0,1.668,-.318,.516,.274,wood)
    m.crest(0,1.679,-.312,.468,.201,brass)
    m.star(0,1.769,-.182,.091,amber)
    for j in range(4):
        for k in range(3):
            x,y=(k-1)*.221,.826+j*.22
            m.poly([(x-.108,y),(x,y+.11),(x+.108,y),(x,y-.11)],-.209,berry,.041)
            m.dot(x,y,-.193,.028,gold)
    # A book left open on the cushion, with a red bookmark trailing over the edge.
    for s in [-1,1]:
        m.box(s*.139,.621,.203,.272,.041,.386,teal)
        m.soft(s*.134,.662,.201,.268,.057,.349,pages,.42,10,6)
        for j in range(7):m.box(s*.137,.694,.11+j*.032,.189-.037*(j%2),.005,.011,wood)
    m.box(-.02,.697,.214,.031,.007,.397,red)
    rod((-.02,.697,.411),(-.026,.411,.485),.015,red)
    m.dot(-.026,.41,.486,.027,gold)
    ship('chair')

    # A turning astrolabe on the floor under the spell.
    for r in [.489,.738,.804]:
        m.ring(0,0,0,r,r,.008,lilac,1)
    for j in range(12):
        a=tau*j/12
        def mark(d,t=0):return (sin(a+t)*d,.007,d*cos(a+t))
        for s in [-1,1]:
            rod(mark(.721),mark(.488,.142*s),.007,ice)
            rod(mark(.809),mark(.892,.056*s),.009,gold)
        rod(mark(.485),mark(.485,2.618),.006,lilac)
    ship('sigil')

if __name__ == "__main__":
    wizard()
    window()
    interiors()
    fire()
    canopy()
    nook()
