"""Alice's furniture and articulated toys. Run blender -b -P art_pipeline/bedroom_props.py"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
import alice_room as art
from alice_room import Model,INK,BLACK,OAK,WINE,BERRY,PLUM,ROSE,PINK,BLUSH,BONE,GOLD,BRASS,BLUE,MINT,LEAF,LILAC,PAPER,tint,moon,drawer,ROOT
from math import sin,cos,pi,tau,copysign
import bpy

art.OUT=ROOT/'assets/models/props'
bpy.ops.wm.read_factory_settings(use_empty=True)
SILVER='b5afce'
CREAM='ffe7d4'
CHAR='30263f'
BUBBLE='ff4682'
STEEL='79647f'
def curve(t,p):
    return copysign(abs(t)**p,t)


class Prop(Model):
    def turn(self,x,y,z,r,h,d,c,n=16,m=8,p=1):
        def at(i,j):
            a=i*tau/n
            b=pi*(j/m-.5)
            return (x+r*curve(cos(a)*cos(b),p),y+h*curve(sin(b),p),z+d*curve(sin(a)*cos(b),p))
        for j in range(m):
            for i in range(n):
                pts=[at(i,j),at(i,j+1),at(i+1,j+1),at(i+1,j)]
                self.face(pts[1:] if j==0 else pts[:2]+pts[3:] if j==m-1 else pts,tint(c,.85+.15*j/m))

    def disc(self,x,y,z,r,h,c,n=32):
        self.tube((x,y-h/2,z),(x,y+h/2,z),r,c,n)

    def bevel(self,x,y,z,w,h,d,c):
        self.turn(x,y,z,w/2,h/2,d/2,c,16,8,.26)

    def spool(self,x,z,levels,n=24):
        for (y,r,_),(v,s,c) in zip(levels,levels[1:]):
            for i in range(n):
                u,t=i*tau/n,(i+1)*tau/n
                self.face([(x+r*cos(u),y,z+r*sin(u)),(x+s*cos(u),v,z+s*sin(u)),
                           (x+s*cos(t),v,z+s*sin(t)),(x+r*cos(t),y,z+r*sin(t))],c)

    def ship(self,name):
        obj=self.publish(name)
        i=len(bpy.context.scene.objects)-1
        obj.location=((i%6)*1.9,i//6*1.8,0)


def lamp():
    a=Prop()
    a.spool(0,0,[(0,.119,None),(.018,.125,INK),(.025,.122,GOLD),(.042,.102,PLUM),(.057,.06,INK),(.21,.018,BRASS)])
    a.turn(0,.128,0,.086,.077,.074,CREAM,24,14,.82)
    a.bevel(0,.082,.038,.107,.052,.07,BONE)
    for i in [-1,1]:
        a.turn(.035*i,.13,.064,.026,.028,.011,PLUM)
        a.star(.036*i,.132,.076,.011,ROSE)
        a.turn(i*.085,.107,.005,.014,.02,.017,GOLD)
    a.poly([(0,.116),(.009,.098),(-.009,.098)],.076,OAK)
    for i in range(-2,3):a.box(i*.014,.073,.074,.003,.018,.006,OAK)
    a.disc(0,.2,0,.044,.013,INK)
    for i in range(32):
        def pt(j,top):
            t=j*tau/32
            r=(.105 if top else .163)-.009*(j%2)
            return (r*cos(t),.405 if top else .227,r*sin(t))
        a.face([pt(i,0),pt(i,1),pt(i+1,1),pt(i+1,0)],'971345' if i%2 else 'db3267')
        if i%2==0:
            p=pt(i,0)
            a.tube(p,pt(i,1),.0024,PLUM)
            a.tube(p,(p[0],.208,p[2]),.0028,GOLD)
            a.turn(p[0],.202,p[2],.006,.011,.006,BLUSH,6,4)
    for y,r in [(.228,.165),(.403,.108)]:
        a.spool(0,0,[(y-.009,r,None),(y+.004,r,INK),(y+.008,r,GOLD)],32)
    a.ship('nightstand_lamp')


def fan():
    a=Prop()
    a.spool(0,0,[(-.44,.02,None),(-.425,.067,GOLD),(-.398,.124,PLUM),(-.384,.15,BRASS),
                 (-.365,.151,INK),(-.356,.152,GOLD),(-.31,.178,CHAR),(-.244,.18,BLACK),
                 (-.225,.168,BRASS),(-.185,.098,PLUM),(-.172,.04,GOLD),(-.067,.034,BLACK),
                 (-.054,.125,BRASS),(0,.149,PLUM)])
    a.turn(0,-.401,0,.094,.066,.094,'ffb889')
    for i in range(24):
        t=i*tau/24
        a.disc(.163*cos(t),-.317,.163*sin(t),.008,.056,GOLD,6)
    a.tube((.089,-.39,.02),(.089,-.536,.02),.003,GOLD)
    a.turn(.089,-.539,.02,.013,.026,.013,ROSE)
    a.ship('ceiling_fan_mount')
    a=Prop()
    for j in range(5):
        t=j*tau/5
        def pos(u,v,y=0):
            return (u*cos(t)-v*sin(t),y+v*.14,v*cos(t)+u*sin(t))
        def flat(poly,y,c):
            a.face([pos(u,v,y) for u,v in poly],c)
        blade=[(.229,-.054),(.69,-.09),(.78,-.051),(.81,.018),(.757,.086),(.69,.098),(.229,.058)]
        flat(blade,-.012,INK)
        flat(blade[::-1],.012,PLUM)
        for p,q in zip(blade,blade[1:]+blade[:1]):
            a.face([pos(*p,-.012),pos(*p,.012),pos(*q,.012),pos(*q,-.012)],BRASS)
        flat([(.25,-.041),(.677,-.073),(.765,-.03),(.782,.023),(.71,.073),(.25,.04)],-.014,WINE)
        for side in [-1,1]:
            a.tube(pos(.133,0),pos(.305,.032*side,-.021),.013,GOLD)
        for c,k,y in [(GOLD,.054,-.017),(INK,.037,-.019),(BUBBLE,.021,-.021)]:
            flat([(.69-k,0),(.69,-k*.74),(.69+k,0),(.69,k*.74)],y,c)
        flat([(.34,0),(.52,-.012),(.61,0),(.52,.012)],-.018,BRASS)
    a.ship('ceiling_fan_blades')


def computer():
    a=Prop()
    # Local +Z is the front. Shell seams, cartridge slots, power lights and cables.
    shell='b7a1b4'
    a.bevel(.04,.032,-.055,.308,.064,.259,STEEL)
    a.bevel(.04,.24,-.086,.46,.373,.332,shell)
    a.frame(.04,.253,.085,.434,.32,.021,.018,'dfcbd0')
    a.bevel(.04,.259,.097,.39,.274,.054,INK)
    a.bevel(.04,.259,.109,.363,.252,.045,'2f204a')
    a.box(.04,.262,.133,.305,.17,.004,'553975')
    a.box(.04,.323,.136,.305,.022,.004,'c84e8b')
    moon(a,.035,.256,.139,.047,'ffc286')
    for i in range(7):
        a.star(-.096+i*.045,.265+.032*sin(1.6*i),.141,.006+(i%3)*.004,'f6cfe4')
    for i in range(4):a.box(-.085+i*.031,.193,.138,.023,.012,.003,['fa7a9e',GOLD,LILAC,MINT][i])
    a.box(.04,.096,.086,.286,.025,.021,STEEL)
    for i in range(7):a.box(-.09+.015*i,.098,.1,.009,.012,.008,CHAR)
    a.oval(.165,.096,.104,.013,.013,'8bffef',12)
    a.bevel(-.324,.229,-.078,.198,.458,.38,'c5afc1')
    for j in range(3):
        a.box(-.324,.394-j*.05,.116,.159,.04,.012,STEEL)
        a.box(-.324,.4-j*.05,.125,.123,.008,.009,INK)
    for j in range(8):a.box(-.324,.048+.013*j,.111,.144,.006,.01,OAK)
    for i in range(2):
        a.oval(-.358+.055*i,.239,.12,.022,.022,CHAR,12,.009)
        a.oval(-.358+.055*i,.239,.121,.013,.013,[PINK,MINT][i])
    a.star(-.33,.18,.12,.025,BERRY)
    for i in range(9):
        a.box(-.424,.331,-.198+.018*i,.005,.13,.008,STEEL)
        a.box(.269,.259,-.2+.021*i,.007,.119,.011,STEEL)
    a.bevel(.026,.016,.207,.43,.031,.137,STEEL)
    for j in range(5):
        for i in range(15):
            if j==4 and 3<i<10:continue
            a.box(-.166+i*.027,.038,.158+j*.024,.024,.014,.021,ROSE if i in [0,14] else CREAM if j<4 else PINK)
    a.box(.023,.037,.254,.162,.014,.021,BLUSH)
    a.bevel(.312,.005,.178,.144,.009,.15,PLUM)
    a.turn(.312,.022,.177,.036,.022,.055,ROSE)
    a.box(.312,.042,.166,.006,.009,.035,INK)
    a.strand([(.312,.022,.13),(.34,.01,.059),(.3,.008,-.113),(.202,.01,-.157)],.004,INK)
    a.ship('pc_crt_setup')


def chair():
    a=Prop()
    a.disc(0,.238,0,.046,.341,BLACK)
    a.disc(0,.296,0,.051,.067,STEEL)
    for i in range(5):
        t=i*tau/5
        x,z=.281*cos(t),.281*sin(t)
        a.tube((0,.135,0),(x,.087,z),.029,CHAR,8)
        a.tube((0,.153,0),(x,.103,z),.012,ROSE)
        a.disc(x,.07,z,.024,.051,STEEL)
        a.turn(x,.038,z,.044,.038,.042,INK,10,6,.53)
        a.turn(x,.038,z,.026,.025,.044,ROSE,8,6)
    a.bevel(0,.433,0,.531,.118,.504,BLACK)
    a.bevel(0,.455,0,.53,.041,.505,BUBBLE)
    a.bevel(0,.502,0,.466,.083,.49,PLUM)
    a.bevel(0,.891,.202,.46,.83,.142,INK)
    a.bevel(0,.907,.188,.476,.818,.141,ROSE)
    a.bevel(0,.885,.135,.363,.716,.108,CHAR)
    a.bevel(0,.905,.266,.397,.735,.036,CHAR)
    for s in [-1,1]:
        a.bevel(s*.218,.88,.127,.09,.672,.187,WINE)
        a.bevel(s*.235,.876,.188,.032,.656,.14,PINK)
        a.bevel(s*.283,.567,0,.048,.251,.054,INK)
        a.bevel(s*.288,.689,0,.073,.047,.31,CHAR)
        a.bevel(s*.288,.71,0,.065,.017,.296,ROSE)
        ear=[(s*.096,1.277),(s*.237,1.421),(s*.228,1.239)]
        a.poly(ear,.263,INK,.112)
        a.face([(x,y,.151) for x,y in (ear if s>0 else ear[::-1])],INK)
        a.poly([(s*.139,1.288),(s*.22,1.383),(s*.209,1.278)],.265,PINK)
        # Painted stripe over the flat cut edge of each ear.
        a.tube((s*.222,1.285,.208),(s*.234,1.405,.208),.008,ROSE)
        for i in range(13):
            a.box(s*.17,.628+i*.045,.284,.005,.02,.005,BERRY)
    for y in [.633,1.167]:a.bevel(0,y,.06,.321,.133,.114,ROSE)
    a.oval(0,1.005,.29,.137,.137,PLUM,24)
    moon(a,-.02,1.009,.293,.098,BLUSH)
    a.star(.04,1.003,.296,.051,PINK)
    for i in range(4):a.box(0,.684+.045*i,.289,.09+i*.021,.011,.009,WINE)
    a.ship('gamer_chair')


def deck():
    a=Prop()
    for y,w,h,d,c in [(.028,.45,.056,.321,INK),(.089,.526,.102,.379,WINE),(.135,.528,.016,.388,BRASS),(.15,.51,.019,.373,CHAR)]:
        a.bevel(0,y,0,w,h,d,c)
    a.bevel(0,.278,-.184,.518,.27,.035,WINE)
    a.frame(0,.278,-.16,.494,.242,.014,.018,GOLD)
    a.box(0,.284,-.157,.46,.209,.009,PLUM)
    moon(a,-.01,.293,-.149,.073,PINK)
    for i in range(9):a.star((i-4)*.047,.27+.047*sin(i*4),-.146,.011+.006*(i%2),GOLD)
    for i in range(12):a.box(-.203+i*.018,.089,.19,.01,.044,.013,INK)
    for i in range(3):
        x=.082+i*.059
        a.oval(x,.087,.202,.022,.022,INK,16,.018)
        a.oval(x,.087,.205,.017,.017,GOLD)
        a.box(x,.096,.207,.004,.015,.003,CREAM)
    for i in range(6):a.disc(-.034,.159+i*.002,-.013,.151-i*.014,.003,STEEL if i%2==0 else INK,48)
    a.disc(-.034,.174,-.013,.006,.034,GOLD)
    a.disc(.179,.183,-.108,.035,.052,BRASS)
    a.strand([(.179,.219,-.108),(.181,.218,.012),(.103,.185,.086)],.009,SILVER, )
    a.box(.108,.184,.083,.034,.022,.037,ROSE)
    a.ship('record_player')


def drawers():
    for night in [False,True]:
        w,h,d=(.525,.237,.409) if night else (1.206,.26,.586)
        for i in range(2 if night else 3):
            a=Prop()
            drawer(a,0,0,0,w,h)
            a.box(0,-h*.42,-d/2,w-.022,.024,d,BRASS)
            for s in [-1,1]:
                a.box(s*(w/2-.031),-.027,-d/2,.028,h*.68,d,OAK)
                a.box(s*(w/2-.031),h*.22,-d/2,.032,.013,d,BRASS)
            a.box(0,-.015,-d,w-.061,h*.78,.024,OAK)
            for j in range(2 if night else 3):
                width=.186 if night else .338
                x=(j-(.5 if night else 1))*(width+.028)
                depth=d*.65
                y=-h*.42+.017
                for n in range(3):
                    c=[OAK,ROSE,CHAR,MINT,WINE,LILAC,BLUE,BERRY][(i*3+j*5+n)%8]
                    y+=.029
                    a.bevel(x,y,-d*.435,width,.055,depth,c)
                    a.bevel(x,y+.004,-d*.119,width*.78,.032,.019,tint(c,.72))
                    y+=.022
                for s in [-1,1]:
                    a.bevel(x+s*width*.37,y,-d*.49,width*.22,.027,depth*.67,tint(c,1.16))
                for k in range(3):
                    a.box(x,y+.006,-d*.226-.025*k,width*.46,.006,.013,BONE if i%2 else PINK)
                if not night:
                    a.turn(x,y+.003,-d*.592,.069,.01,.04,INK)
                    a.turn(x,y+.007,-d*.607,.054,.009,.034,tint(c,1.45))
                    a.box(x,y+.017,-d*.615,.042,.004,.021,PAPER)
            a.ship('bedside_'+str(i) if night else 'dresser_'+str(i))


def plushies():
    art.OUT=art.OUT/'plushies'
    for k,(id,c,accent) in enumerate([('kitty_bow','fff0d6','e32c61'),('goth_bunny','ff87ba',PLUM),
                ('horned_kitty','554264','f44980'),('stitched_bear','a18191','62223d'),('velvet_bat','39274b','a279da')]):
        a=Prop()
        a.turn(0,-.054,0,.105,.113,.083,c,20,12)
        a.turn(0,-.06,.059,.068,.082,.032,tint(c,1.23))
        a.turn(0,.13,0,.148,.122,.117,c,28,18,.89)
        for s in [-1,1]:
            if k in [0,2,4]:
                for r,z,col in [(1,.049,c),(.62,.055,accent)]:
                    a.poly([(s*(.099+u*r),.217+v*r) for u,v in [(-.066,-.013),(.022,.08),(.045,-.042)]],z,col,.083*r)
            elif k==3:
                a.turn(s*.106,.219,0,.048,.05,.031,c)
                a.turn(s*.106,.219,.024,.034,.035,.016,accent)
            if k==2:
                a.strand([(s*.051,.224,.052),(s*.055,.263,.044),(s*.04,.284,.036)],.017,INK)
                a.turn(s*.047,.274,.039,.017,.008,.018,GOLD)
            if k==4:
                a.poly([(s*x,y) for x,y in [(.064,.013),(.169,.037),(.22,.007),(.197,-.067),(.166,-.046),(.136,-.084),(.089,-.075)]],-.028,c,.021)
                a.strand([(s*.08,-.035,-.023),(s*.165,.019,-.023),(s*.203,.003,-.023)],.006,accent)
            x=.057*s
            a.turn(x,.133,.109,.025,.03,.012,INK,16,10)
            if s==1 and k in [1,3]:
                for m in [-1,1]:a.tube((x-.012,.132+m*.014,.121),(x+.012,.132-m*.014,.121),.003,PINK)
            else:
                a.turn(x-.006,.143,.121,.008,.009,.004,CREAM,8,6)
                a.turn(x+.006,.125,.121,.005,.005,.003,accent,8,6)
            a.turn(s*.087,.095,.089,.023,.011,.012,'fa7995',12,6)
            a.turn(s*.016,.092,.109,.023,.019,.014,BONE)
            a.strand([(0,.093,.125),(.011*s,.085,.124),(.022*s,.091,.123)],.002,INK)
            if k==4:a.poly([(s*.016,.086),(s*.024,.085),(s*.02,.071)],.127,CREAM)
            a.turn(s*.035,.012,.09,.039,.026,.017,accent)
            a.turn(s*.044,.016,.103,.018,.009,.005,tint(accent,1.44))
        for j in range(9):
            y=.157+j*.01
            a.tube((-.017,y,(.121**2-(y-.135)**2)**.5),(-.005,y+.004,(.121**2-(y-.135)**2)**.5),.0016,tint(c,.57))
        a.turn(0,.105,.124,.012,.008,.006,OAK)
        a.turn(0,.012,.114,.017,.018,.012,GOLD)
        a.oval(0,-.055,.094,.029,.029,accent,16,.005)
        a.star(0,-.055,.095,.02,BONE)
        if k==0:
            for s in [-1,1]:a.turn(-.083+s*.025,.224,.088,.031,.027,.019,accent)
            a.turn(-.083,.224,.104,.015,.019,.01,BUBBLE)
        a.ship(id+'_body')
        for part,r,h in [('arm',.035,.069),('leg',.042,.071),('ear',.037,.108)]:
            if part=='ear' and k!=1:continue
            a=Prop()
            a.turn(0,-h*.81,0,r,h,r*.91,c)
            if part=='ear':a.turn(0,-h,.017,r*.62,h*.71,.017,accent)
            else:
                a.disc(0,-h*.87,0,r*1.01,.014,accent,16)
                a.turn(0,-1.51*h,r*.42,r*1.09,.035,r,c)
                a.turn(0,-1.53*h,r*1.31,r*.46,.014,.006,'d26c91')
            a.ship(id+'_'+part)


def grooves():
    a=Prop()
    for i in range(13):
        r=.067+i*.007
        for j in range(56):
            u,v=j*tau/56,(j+1)*tau/56
            col=STEEL if j%28 in [3,4,5,6] else CHAR
            a.face([(r*cos(u),.0047,r*sin(u)),(r*cos(v),.0047,r*sin(v)),
                    ((r+.0024)*cos(v),.0047,(r+.0024)*sin(v)),((r+.0024)*cos(u),.0047,(r+.0024)*sin(u))],col)
    a.disc(0,.006,0,.01,.002,INK)
    a.disc(.027,.006,0,.012,.001,CREAM)
    a.ship('record_grooves')


grooves()
lamp()
fan()
chair()
computer()
deck()
drawers()
plushies()
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/bedroom_props.blend'),compress=True)
