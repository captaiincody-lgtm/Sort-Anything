"""Late supper. Run blender -b --factory-startup -P art_pipeline/kitchen.py."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from hearth import (Kit, art, ROOT, bpy, rng, pick, rnd, pi, tau, sin, cos, tint,
                    ink, coal, wood, oak, warm, brass, gold, ivory, rose, wine,
                    ruby, pine, teal, jade, sky, blue, plum, lilac, peach, picture)
import wave, struct

art.OUT=ROOT/'assets/models/kitchen'
art.OUT.mkdir(exist_ok=True)
rng.seed(3182)
cream='fff1d5'
porcelain='d4ebeb'
steel='8ea4b1'
dark='352535'
mint='afdcbe'
red='ba2b42'
cran='831d32'
amber='ff9a35'
apricot='ef8152'
lime='86b74b'
spruce='286461'
milk='fffef1'


def produce(a,x,y,z,c,r):
    a.soft(x,y,z,r*2,r*1.89,r*2,c,.87,10,6)
    a.tube((x,y+.7*r,z),(x+.22*r,y+1.23*r,z),.004,wood)
    a.leaf(x,y+r,z,-r*.74,.33*r,.003,r*.28,lime)


def jar(a,x,y,z,c,r=.046,h=.15,lid=brass):
    a.lathe(x,z,[(y,r*.8,ink),(y+.01,r,c),(y+h*.71,r,c),(y+h*.84,r*.86,c),(y+h*.92,r*.83,lid)],14)
    a.disc(x,y+h*.938,z,r*.91,h*.12,lid,14)
    a.disc(x,y+h*.98,z,r*.685,h*.05,tint(lid,1.2),14)
    a.oval(x,y+.44*h,z+r+.001,r*.7,h*.216,cream,12)
    a.oval(x,y+.44*h,z+r+.002,r*.31,h*.117,c,10)
    a.box(x-.58*r,y+h*.49,z+r*.836,.004,h*.46,.003,porcelain)


def carton(a,x,y,z,c,h=.264):
    a.box(x,y+h*.446,z,.116,h*.89,.112,cream)
    a.box(x,y+h*.323,z,.118,h*.497,.114,c)
    for s in [-1,1]:
        a.poly([(x-.058,y+h*.89),(x,y+h),(x+.058,y+h*.89)],z+.056,c,.112)
        a.box(x,y+h*.985,z,.013,.033,.111,c)
    a.oval(x,y+h*.417,z+.059,.041,.026,ivory)
    a.star(x,y+.413*h,z+.062,.019,c)


def bottle(a,x,y,z,c,h=.243):
    a.lathe(x,z,[(y,.034,coal),(y+.01,.042,c),(y+h*.62,.042,c),(y+h*.76,.019,c),(y+h,.018,c)],12)
    a.disc(x,y+h*.47,z,.043,.072,cream,12)
    a.disc(x,y+h,z,.022,.023,gold,12)
    a.oval(x,y+h*.462,z+.044,.022,.022,c,12)


def cabinet(a,x,y,z,w,h,c,drawer=False,left=False):
    a.box(x,y,z,w,h,.038,c)
    a.frame(x,y,z+.022,w-.032,h-.028,.024,.022,tint(c,1.18))
    a.frame(x,y,z+.027,w-.09,h-.083,.01,.009,tint(c,.64))
    if drawer:
        for s in [-1,1]:a.oval(x+s*.076,y,z+.05,.018,.018,brass,10,.03)
        a.tube((x-.082,y,z+.058),(x+.082,y,z+.058),.011,gold,10)
    else:
        u=x+(w/2-.084)*(1 if left else -1)
        v=y+(h/2-.111)*(-1 if y>1.3 else 1)
        a.oval(u,v,z+.035,.039,.039,brass,12)
        a.soft(u,v,z+.061,.044,.045,.052,gold,.81,8,5)


def cold_storage():
    # Local origin is the bottom center of the rear wall. Leave the door racks
    # a clear 16 cm recess in front of the stationary food.
    a=Kit()
    a.soft(0,.075,.35,.964,.147,.682,ink,.27)
    a.box(0,1.13,.048,1.016,2.086,.095,steel)
    for s in [-1,1]:
        a.soft(.479*s,1.117,.39,.076,2.097,.736,red,.179)
        a.box(.443*s,1.108,.398,.026,2.006,.681,porcelain)
    for y in [.132,1.382,2.119]:
        a.soft(0,y,.39,1.026,.102,.734,red,.227)
        a.box(0,y,.425,.911,.105,.623,cream)
    a.box(0,1.15,.099,.887,1.955,.022,'b6d1d1')
    for y in [.467,.774,1.076,1.836]:
        a.box(0,y,.343,.887,.025,.469,porcelain)
        a.box(0,y,.587,.883,.033,.027,steel)
        a.box(0,y+.009,.603,.844,.008,.005,milk)
    for y in [1.27,1.966]:
        for i in range(12):a.box(-.225+i*.041,y,.122,.024,.066,.019,steel)
        a.box(0,y+.045,.465,.422,.032,.134,milk)
    # Crispers, citrus, peppers, greens.
    for i in [-1,1]:
        x=.207*i
        a.soft(x,.263,.355,.394,.149,.435,'8bbcc0',.29)
        a.box(x,.317,.573,.371,.039,.027,porcelain)
        for j in range(3):
            for k in range(2):
                produce(a,x-.122+j*.116,.365,.27+.145*k,pick([red,amber,gold]) if i<0 else pick([lime,teal,jade]),rnd(.06,.073))
    for i in range(3):
        carton(a,-.344+i*.143,.48,.434,[sky,mint,apricot][i],.245)
        jar(a,.088+.121*i,.48,.443,[ruby,wine,pine][i],.051,.169)
    a.disc(-.195,.811,.388,.187,.042,cream)
    for i in range(2):
        x=-.232+i*.074
        a.face([(x,.84,.504),(x+.132,.84,.303),(x-.067,.84,.277)],'ffaa46')
        a.tube((x-.067,.847,.277),(x+.132,.847,.303),.017,oak)
        for u in [-.012,.056]:a.disc(x+u,.848,.342,.026,.006,red,8)
    for j in range(2):
        a.soft(.204,.838+.102*j,.372,.316,.099,.284,[peach,ivory][j],.22)
        a.soft(.204,.883+.102*j,.372,.333,.023,.299,[teal,ruby][j],.24)
    for i in range(3):
        bottle(a,-.362+i*.109,1.089,.416,[pine,amber,ruby][i],.205)
    a.soft(.191,1.132,.425,.383,.086,.242,'9cc7a9',.29)
    for i in range(5):
        for j in range(2):a.soft(.047+.072*i,1.179,.381+.093*j,.061,.11,.067,cream,.85,10,6)
    for j in range(3):
        a.soft(.239,1.49+j*.111,.326,.311,.099,.335,[plum,blue,teal][j],.38)
        a.box(.238,1.491+j*.111,.495,.18,.054,.01,cream)
        a.star(.238,1.491+j*.111,.502,.022,rose)
    for i in range(4):
        x=-.307+i*.202
        a.disc(x,1.932,.397,.086,.161,[lilac,peach,sky,mint][i])
        a.disc(x,2.011,.397,.09,.024,cream)
        a.oval(x,1.937,.485,.048,.043,ivory)
        a.star(x,1.937,.489,.028,ruby)
    for i in range(2):
        x=.033+i*.206
        a.box(x,2.306,.341,.184,.324,.101,[teal,amber][i])
        a.oval(x,2.307,.394,.078,.077,ivory)
        a.star(x,2.307,.396,.054,ruby)
    a.ship('larder')
    for frozen in [False,True]:
        a=Kit()
        h=.736 if frozen else 1.22
        a.soft(0,0,0,1.01,h,.127,red,.221)
        a.soft(0,0,.031,.99,h-.035,.093,'d63d46',.244)
        a.soft(0,0,-.061,.871,h-.099,.039,cream,.21)
        a.box(0,-h*.5+.039,.062,.926,.012,.013,cran)
        for y in [-.216,.216]:
            a.oval(-.393,y,.119,.042,.042,steel,14,.058)
        a.soft(-.393,0,.132,.056,.499,.069,ivory,.53)
        a.box(-.393,0,.165,.022,.423,.009,gold)
        for j in range(3):
            a.box(.293,-h*.5+.086+j*.022,.073,.239-.035*j,.01,.012,ivory)
        for y in ([-.22] if frozen else [-.469,-.053,.302]):
            a.box(0,y,-.147,.746,.025,.145,porcelain)
            a.box(0,y+.043,-.223,.75,.096,.022,steel)
            a.box(0,y+.093,-.222,.753,.014,.025,cream)
            for s in [-1,1]:a.box(.37*s,y+.052,-.146,.014,.113,.148,porcelain)
            for i in range(6):
                if frozen:jar(a,-.288+i*.115,y+.013,-.15,pick([lilac,ruby,sky]),.049,.153,cream)
                else:bottle(a,-.277+i*.112,y+.015,-.15,pick([pine,ruby,amber,peach]),.187+.036*(i%3))
        if frozen:
            a.box(.171,.004,.081,.242,.277,.009,ivory)
            for j in range(4):a.box(.161,.056-j*.029,.088,.172-j*.016,.008,.009,blue)
            a.oval(.171,.128,.108,.028,.026,teal,14,.023)
            a.box(-.148,-.016,.082,.173,.233,.008,cran)
            a.oval(-.148,-.023,.091,.064,.07,ivory)
            a.star(-.148,-.022,.096,.045,red)
            a.oval(-.164,.1,.107,.024,.022,gold,12,.02)
        else:
            for x,c in [(-.068,gold),(.204,sky)]:a.oval(x,.386,.111,.025,.025,c,14,.023)
            a.box(-.222,.023,.08,.103,.306,.008,cream)
            for y in [-.074,.023,.119]:
                a.box(-.222,y,.086,.091,.088,.006,blue)
                a.oval(-.222,y,.091,.033,.038,ink)
                a.oval(-.222,y-.008,.097,.024,.023,peach)
        a.ship('ice_door' if frozen else 'chill_door')


def microwave():
    a=Kit()
    for s in [-1,1]:
        a.soft(s*.374,.247,0,.064,.426,.499,cran,.33)
        a.box(s*.327,.249,0,.031,.371,.472,cream)
        for t in [-1,1]:a.disc(s*.324,.016,.189*t,.027,.032,ink)
    for y in [.068,.438]:
        a.soft(0,y,0,.811,.079,.506,red,.251)
        a.box(-.063,y,.011,.574,.082,.478,ivory)
    a.box(0,.26,-.22,.794,.387,.052,steel)
    a.box(.298,.255,0,.193,.426,.481,red)
    a.box(.3,.253,.242,.182,.422,.023,cran)
    a.soft(.3,.377,.258,.166,.084,.025,coal,.29)
    for i in range(3):
        for j in range(3):a.oval(.25+.051*i,.286-.049*j,.268,.017,.017,ivory,10,.019)
    a.oval(.301,.116,.274,.042,.042,brass,14,.026)
    a.oval(.3,.116,.28,.029,.029,gold)
    a.disc(-.059,.117,.012,.192,.015,steel,32)
    a.disc(-.059,.128,.012,.181,.011,porcelain,32)
    a.ship('microwave')
    a=Kit()
    a.frame(0,0,0,.609,.422,.054,.065,red)
    a.frame(0,0,.026,.5,.312,.015,.016,ink)
    a.frame(0,0,-.031,.539,.348,.012,.02,ink)
    for y in [-.126,.126]:a.box(.269,y,.049,.036,.032,.068,steel)
    a.soft(.269,0,.079,.037,.296,.044,ivory,.52)
    a.ship('micro_door')


def dinner():
    a=Kit()
    a.soft(0,.019,0,.298,.038,.202,coal,.278)
    a.soft(0,.035,0,.307,.016,.21,ink,.226)
    a.soft(0,.043,0,.29,.01,.193,'522e32',.238)
    a.ring(0,.043,0,.15,.102,.004,brass,.26)
    a.box(.046,.048,0,.007,.018,.199,ink)
    a.box(.097,.048,0,.093,.018,.007,ink)
    a.ship('tray')
    a=Kit()
    a.soft(0,.055,0,.321,.066,.221,'36789d',.208)
    a.soft(0,.087,0,.299,.012,.204,'519aaa',.19)
    a.box(-.081,.094,0,.115,.004,.201,cran)
    a.oval(-.079,.059,.111,.017,.019,gold,10)
    a.box(.023,.056,.111,.141,.023,.003,ivory)
    a.star(.117,.059,.113,.023,ivory)
    a.disc(.057,.097,0,.074,.005,ivory,24)
    for j in range(4):a.soft(.044,.101+j*.003,0,.075,.004,.088,[apricot,ruby,amber,gold][j],.37,8,4)
    for j in range(6):a.disc(.109,.1,-.033+.012*j,.007,.005,lime,7)
    a.ship('sleeve')
    for portion in range(3):
        a=Kit()
        if portion==0:
            for j,c in enumerate([amber,ruby,ivory,apricot,ruby,gold]):
                a.soft(-.047,.051+.007*j,0,.162,.011,.159,c,.285,16,5)
            for i in range(33):
                a.soft(rnd(-.117,.019),.091,rnd(-.074,.073),rnd(.008,.023),.007,.012,pick([ruby,apricot,ivory,teal]),.77,7,4)
            for x in [-.103,-.059,-.003]:
                a.strand([(x+.007*sin(i*2),.095,-.069+i*.014) for i in range(11)],.003,cream)
        if portion==1:
            for j in range(5):
                for i in range(5):
                    a.soft(.061+i*.017,.058+rnd(0,.012),.017+.016*j,.018,.017,.017,pick(['5c9c47',lime,'a5d64b',apricot]),.9,7,4)
        if portion==2:
            for i in range(2):
                a.soft(.095,.059+i*.025,-.051,.077,.024,.068,oak,.418)
                a.soft(.095,.071+i*.025,-.051,.068,.006,.061,ivory,.448)
                for j in range(9):a.disc(rnd(.066,.121),.075+i*.025,rnd(-.079,-.026),.004,.002,pick([pine,teal,gold]),6)
        a.ship(['lasagna','peas','toast'][portion])

def cabinetry():
    for wall in [False, True]:
        a=Kit()
        pieces=[(-5.96,-5.36),(-5.36,-4.98),(-4.22,-3.62),(-3.62,-2.75),(-2.75,-1.75),(-1.75,-1.15),(-1.15,-.25),(-.25,.35),(.35,1.3),(1.3,2.22)]
        if wall:pieces=[(-1.48,-.92),(-.92,-.32),(-.32,.28),(.28,.88),(.88,1.48)]
        for j,(l,r) in enumerate(pieces):
            w=r-l
            x=(l+r)*.5
            if wall and j==2:
                a.soft(x,.451,.33,w-.012,.81,.045,steel,.162)
                a.box(x,.765,.366,w-.035,.144,.036,ink)
                a.box(x,.767,.388,.183,.015,.008,jade)
                a.box(x,.641,.387,.41,.031,.052,ivory)
                continue
            if j in [0,2,5,9] or (wall and j==3):
                for y,h in [(.241,.261),(.501,.228),(.738,.211)]:
                    cabinet(a,x,y,.336,w-.019,h,spruce,True)
            else:
                count=2 if w>.55 else 1
                for i in range(count):
                    cabinet(a,l+w/count*(i+.5),.475,.336,w/count-.017,.732,spruce,False,i==0)
            a.box(x,.085,.342,w,.04,.045,brass)
            a.box(x,.032,.339,w,.063,.027,coal)
        sections=[(-6.60,-5.041),(-4.156,-2.974),(-1.516,2.224)] if not wall else [(-1.48,1.773)]
        for li,ri in sections:
            w=ri-li
            x=(li+ri)*.5
            a.box(x,2.221,-.159,w,.867,.306,pine)
            for y,h,z,d,c in [(1.812,.066,-.127,.413,wood),(1.848,.011,.037,.07,brass),(2.686,.08,-.124,.432,wood),(2.744,.046,-.114,.459,brass),(2.783,.046,-.109,.472,pine)]:
                a.box(x,y,z,w,h,d,c)
            n=round(w/.518)
            for i in range(n):
                size=w/n
                u=li+size*(i+.5)
                if (not wall and (abs(u-.4)<.52 or abs(u+5.8)<.2)) or (wall and i==2):
                    a.box(u,2.245,.019,size-.019,.764,.026,wood)
                    for row in range(3):
                        y=1.883+row*.247
                        a.box(u,y,.114,size,.024,.217,oak)
                        for k in [-1,0,1]:
                            jar(a,u+size*.294*k,y+.014,.115,pick([apricot,sky,teal,wine,mint]),.055,.14+.031*(row%2),pick([ivory,gold]))
                    for s in [-1,1]:a.box(u+s*(size*.5-.013),2.239,.108,.026,.769,.235,oak)
                else:
                    cabinet(a,u,2.241,.015,size-.019,.773,'517c72',False,i%2==0)
                    a.star(u,2.327,.057,.048,brass)
        for l,r in ([(-1.48,1.439)] if wall else [(-6.6,-4.98),(-4.22,2.225)]):
            a.box((l+r)/2,.872,.357,r-l,.015,.039,brass)
            a.box((l+r)/2,.897,.355,r-l,.028,.041,cream)
        a.ship('west_run' if wall else 'north_run')


def counter():
    a=Kit()
    # Brass swan-neck faucet and the draining board.
    a.tube((0,.905,-.222),(0,1.203,-.222),.022,brass)
    a.strand([(0,1.203+.109*sin(j*pi/14),-.113-.109*cos(j*pi/14)) for j in range(15)],.021,gold)
    a.disc(0,1.181,-.004,.029,.065,brass)
    for s in [-1,1]:
        a.disc(.122*s,.944,-.235,.032,.076,brass)
        a.soft(.14*s,.982,-.235,.122,.03,.049,ivory)
    for i in range(7):
        x=.604+i*.066
        a.strand([(x,.917,-.119),(x,.973,-.119),(x,.973,.148),(x,.917,.148)],.006,steel)
    for z in [-.116,.146]:a.box(.8,.925,z,.439,.013,.014,steel)
    a.tube((.689,1.043,0),(.707,1.043,0),.124,cream,28)
    a.tube((.708,1.043,0),(.712,1.043,0),.096,blue,28)
    a.tube((.712,1.043,0),(.714,1.043,0),.089,cream,28)
    # Café curtain, with gathered folds and scalloped lace.
    a.frame(0,1.979,-.249,1.412,1.386,.093,.081,wood)
    a.frame(0,1.979,-.182,1.312,1.293,.042,.029,brass)
    a.box(0,1.979,-.206,.039,1.252,.044,oak)
    a.box(0,2.153,-.206,1.292,.044,.053,oak)
    a.box(0,1.263,-.168,1.454,.053,.269,oak)
    for s in [-1,1]:
        for j in range(30):
            def curtain(i,b):
                return (s*i*.023,2.727 if b else 2.49-.071*cos(i*pi/6),-.106+.026*cos(i*pi/3))
            face=[curtain(j,0),curtain(j+1,0),curtain(j+1,1),curtain(j,1)]
            a.face(face if s>0 else face[::-1],tint(wine,1.19+.31*cos(j*pi/3)))
            a.tube(curtain(j,0),curtain(j+1,0),.009,peach)
        a.soft(s*.546,1.366,-.113,.143,.144,.141,teal)
        for j in range(9):a.leaf(s*.544,1.415,-.103,rnd(-.1,.106),rnd(.094,.23),.043,.045,pick([pine,teal,jade]))
    a.ship('sink')
    a=Kit()
    a.soft(0,.457,0,.752,.891,.659,red,.129)
    a.box(0,.427,.333,.686,.544,.039,cran)
    a.soft(0,.419,.356,.618,.386,.033,coal,.237)
    a.soft(0,.426,.371,.526,.304,.016,'452843',.283)
    for j in range(4):a.box(0,.331+.065*j,.383,.481,.007,.006,steel)
    a.box(0,.701,.381,.594,.031,.063,gold)
    for i in range(5):
        x=-.282+.142*i
        a.oval(x,.804,.353,.045,.044,ink,14,.03)
        a.oval(x,.804,.374,.038,.037,ivory,14,.019)
        a.box(x,.82,.379,.007,.022,.014,wood)
    for i in range(12):
        z=.422+.012*sin(i*1.35)
        a.box(.022+i*.016,.552,z,.017,.349,.014,cream if i%4 else ruby)
    a.box(0,.891,0,.751,.035,.654,ink)
    for i in [-1,1]:
        for j in [-1,1]:
            x,z=.184*i,.147*j
            a.disc(x,.913,z,.117,.016,steel)
            for r in [.104,.074,.04]:a.ring(x,.929,z,r,r,.009,coal,1)
    a.disc(-.186,.984,.153,.126,.112,teal)
    a.disc(-.186,1.042,.153,.132,.022,brass)
    a.soft(-.186,1.079,.153,.074,.053,.061,ink)
    for s in [-1,1]:a.box(-.186+.147*s,.999,.153,.056,.021,.036,ink)
    a.disc(.172,.966,-.132,.129,.069,coal)
    a.tube((.221,.998,-.094),(.328,1.023,.188),.019,wood)
    a.box(0,2.453,-.157,.391,.884,.308,cran)
    for i in range(14):
        a.box(0,1.898+i*.03,-.037-i*.009,.899-.038*i,.034,.555-.021*i,tint(red,1-i*.018))
    a.box(0,1.858,-.04,.919,.07,.577,brass)
    a.box(0,1.811,-.04,.789,.035,.483,ink)
    a.ship('range')
    a=Kit()
    for j in range(4):
        a.soft(.27, .031+j*.066,0,.215,.066,.179,[apricot,ruby,mint,gold][j],.287)
        a.oval(.27,.029+j*.066,.093,.063,.019,cream)
    a.soft(-.278,.191,0,.32,.374,.296,ink,.241)
    a.soft(-.278,.372,0,.349,.14,.34,teal,.27)
    a.soft(-.278,.137,.137,.219,.219,.217,warm,.65)
    a.disc(-.278,.233,.137,.104,.024,coal)
    a.disc(-.278,.052,.137,.1,.028,steel)
    a.strand([(-.183,.203,.137),(-.126,.201,.137),(-.119,.087,.137),(-.174,.086,.137)],.013,coal)
    a.box(-.27,.378,.172,.138,.046,.017,coal)
    a.oval(-.231,.379,.184,.012,.012,rose)
    a.ship('coffee')
    a=Kit()
    for i in range(2):
        a.box(0,.024+.172*i,0,.56,.028,.167,oak)
        for j in [-1,0,1]:jar(a,j*.164,.04+.172*i,0,[red,amber,teal,wood,cream,wine][3*i+j+1],.046,.141,brass)
    for i in [-1,1]:a.box(.277*i,.19,0,.02,.359,.163,warm)
    bottle(a,.176,0,.223,pine)
    for i in range(2):
        a.soft(-.17+.115*i,.1,.241,.082,.191,.082,ivory if i==0 else ink,.7)
        a.disc(-.17+.115*i,.181,.241,.04,.022,brass)
    a.ship('spices')

def dining():
    a=Kit()
    a.soft(0,.471,-.057,1.916,.84,.821,pine,.137)
    a.soft(0,.903,.04,2.126,.088,1.121,oak,.178)
    for i in range(11):
        a.box(0,.947,-.465+i*.101,2.063,.009,.099,pick(['ba7343','c7844e','cf8752']))
    for i in [-1,0,1]:
        for j in range(3):cabinet(a,i*.618,.22+.249*j,.363,.589,.219,spruce,True)
    for i in [-1,1]:
        a.frame(i*.456,.479,-.469,.801,.637,.044,.026,brass)
        a.box(i*.96,.478,-.064,.037,.726,.664,teal)
    a.soft(0,.975,0,.533,.04,.364,'eab875',.252)
    produce(a,.124,1.076,.036,ruby,.081)
    for j in range(4):
        a.soft(-.174+j*.054,1.021,.044,.046,.058,.126,red,.56)
        a.soft(-.174+j*.054,1.045,.044,.043,.023,.122,ivory,.73)
    a.ship('island')
    a=Kit()
    a.lathe(0,0,[(0,.148,wood),(.113,.225,brass),(.145,.238,oak)])
    for j in range(4):a.ring(0,.021+j*.035,0,.159+j*.021,.159+j*.021,.008,peach,1)
    for i in range(7):produce(a,.145*cos(tau*i/7),.165,.145*sin(tau*i/7),pick([ruby,lime,amber]),.067)
    for i in range(3):
        a.strand([(-.115+j*.023,.236+.0028*(j-5)**2,-.057+i*.042) for j in range(11)],.023,gold if i!=1 else oak)
    a.ship('fruit')
    a=Kit()
    for i in [-1,1]:
        for j in [-1,1]:a.leg(.121*i,.121*j,.625,.025)
    a.ring(0,.232,0,.171,.171,.016,brass,1)
    a.disc(0,.62,0,.216,.06,wood)
    a.soft(0,.69,0,.444,.129,.444,wine,.629)
    a.ring(0,.686,0,.219,.219,.007,peach,1)
    a.ship('stool')
    a=Kit()
    for i in [-1,1]:
        for j in [-1,1]:a.leg(.177*i,.186*j,.449,.027)
        a.box(i*.2,.719,-.203,.047,.698,.054,warm)
        a.soft(i*.2,1.069,-.203,.068,.074,.068,brass)
    a.soft(0,.44,0,.48,.083,.463,wood,.21)
    a.soft(0,.496,0,.462,.092,.448,teal,.416)
    a.ring(0,.491,0,.229,.218,.006,jade)
    a.soft(0,.988,-.203,.438,.118,.064,oak,.31)
    a.box(0,.641,-.203,.39,.042,.043,wood)
    for i in range(5):a.box((i-2)*.069,.794,-.203,.034,.284,.034,warm)
    a.star(0,.99,-.166,.05,gold)
    a.ship('chair')
    a=Kit()
    for s in [-1,1]:
        for t in [-1,1]:a.leg(.734*s,.395*t,.689,.064)
    a.soft(0,.673,0,1.596,.156,.917,wood,.194)
    a.soft(0,.746,0,1.749,.061,1.054,oak,.191)
    a.ring(0,.777,0,.815,.468,.005,brass,.22)
    for i in range(8):
        a.box(0,.783,(i-3.5)*.041,1.634,.009,.041,ruby if i%3 else wine)
    for i in range(2):a.box(0,.789,(i-.5)*.284,1.622,.003,.006,peach)
    a.disc(-.298,.785,.315,.132,.016,cream)
    a.lathe(-.298,.315,[(.797,.057,blue),(.87,.104,blue),(.886,.107,cream)])
    a.disc(-.298,.871,.315,.095,.008,ivory)
    for j in range(19):a.disc(-.299+rnd(-.059,.059),.877,.313+rnd(-.047,.047),.009,.01,pick([peach,amber,red]))
    a.tube((-.288,.872,.33),(-.137,.94,.391),.007,steel)
    a.soft(-.488,.918,-.021,.201,.268,.19,pine,.68)
    for j in range(13):
        x=-.488+rnd(-.17,.17)
        y=rnd(1.136,1.382)
        z=rnd(-.135,.128)
        a.tube((-.488,1.014,-.021),(x,y,z),.005,teal)
        a.leaf(x,y-.088,z,rnd(-.082,.087),.064,.028,.043,jade)
        a.soft(x,y,z,.077,.072,.071,pick([ivory,rose,ruby]),.76,9,6)
    for i in range(3):
        a.box(.436+i*.019,.783+i*.005,-.253,.185,.005,.091,jade)
        a.disc(.413+i*.019,.785+i*.005,-.253,.026,.003,pine)
        x=.109+i*.096
        a.box(x,.781+i*.005,.297,.216,.005,.269,[blue,pine,ivory][i])
    for j in range(6):a.box(.296,.796,.328+.013*j,.144,.002,.006,blue)
    a.box(.293,.796,.231,.158,.002,.073,ruby)
    for j in range(2):a.ring(.292,.798+j*.001,.233,.081-j*.009,.045,.003,rose,1)
    a.soft(.49,.84,-.253,.062,.099,.062,cream)
    a.disc(.49,.892,-.253,.03,.022,steel)
    a.ship('table')
    a=Kit()
    for x in [-.448,.448]:
        a.box(x,.104,0,.067,.234,.371,wood)
        for i in [-.14,.14]:a.tube((x,-.043,i),(x,.32,-.149),.017,brass)
    a.box(0,0,0,1.738,.069,.39,oak)
    a.box(0,.03,.187,1.757,.045,.023,brass)
    for j in range(5):jar(a,-.579+.181*j,.039,.018,[ruby,pine,amber,plum,teal][j],.074,.197+.039*(j%2),ivory)
    a.soft(.524,.166,.03,.296,.268,.264,'b4603c')
    for j in range(5):a.vine(.51+.079*j,.331,.242,.57+.31*sin(j*4))
    for j in range(18):a.leaf(.521,.258,.038,rnd(-.362,.316),rnd(.056,.303),.158,.083,pick([teal,pine,jade,lime]))
    a.ship('herbs')
    a=Kit()
    for j in range(6):
        x=(j-2.5)*.363
        a.oval(x,.523,0,.017,.025,brass)
        a.tube((x,.516,0),(x,.25,.079),.012,wood)
        a.oval(x,.161,.108,.133,.138,brass,24,.035)
        a.oval(x,.161,.119,.116,.121,[warm,teal,red][j%3],24)
        a.oval(x,.161,.123,.087,.091,oak,24)
    a.tube((-1.125,.529,0),(1.125,.529,0),.019,gold,10)
    a.ship('pans')


def sounds():
    # Short appliance cues with soft edges, all synthesized offline.
    rate=22050
    for key,duration in [('latch',.29),('ready',.88),('turntable',5.0)]:
        samples=[]
        for i in range(round(rate*duration)):
            t=i/rate
            if key=='ready':
                u=t%.29
                sample=.185*(sin(tau*875*u)+.16*sin(tau*1750*u))*max(0,1-u/.186)**2*min(1,u*225)
            elif key=='latch':
                u=t if t<.086 else t-.086
                sample=(.31*sin(tau*(170-240*u)*u)+.134*rnd(-1,1))*max(0,1-u/.162)**4
            else:
                sample=.103*sin(tau*117*t)+.043*sin(tau*234*t)+.026*rnd(-1,1)
                sample*=.81+.186*sin(tau*2.3*t)
            samples.append(round(32767*sample*min(1,t*212,(duration-t)*16)))
        with wave.open(str(ROOT/'assets/audio'/('supper_'+key+'.wav')),'wb') as out:
            out.setparams((1,2,rate,0,'NONE','NONE'))
            out.writeframes(struct.pack('<%dh'%len(samples),*samples))


if __name__=='__main__':
    cold_storage()
    microwave()
    dinner()
    cabinetry()
    counter()
    dining()
    sounds()
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/kitchen.blend'),compress=True)
