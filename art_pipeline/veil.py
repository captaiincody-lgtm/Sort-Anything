"""Alice's wardrobe and the visitor. Blender 3.6 --background --factory-startup -P art_pipeline/veil.py"""
import sys
from math import pi,tau,sin,cos,sqrt
from random import Random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import hallows as kit
from hallows import Shop,ROOT,tint
kit.OUT=ROOT/'assets/models/veil'
kit.OUT.mkdir(exist_ok=True)
rng=Random(337)
rnd=rng.uniform
S=(-1,1)
night='0c0915'
ash='1a1224'
smoke='251931'
violet='352444'

def sweep(m,rows,c,n=16,pleat=0,ragged=False):
    # elliptical, fluted sections, with optional torn free edge
    def pt(j,i):
        x,y,z,r,d=rows[j]
        a=tau*i/n
        u=j/(len(rows)-1)
        k=1+pleat*(.35+.65*u)*cos(a*11+u*.69)
        drop=0
        if ragged and j==len(rows)-1:
            drop=(.026+.076*(.5+.5*sin(i*13.52))**2+.048*cos(i*3.11)**6)
        return (x+r*cos(a)*k,y+drop,z+d*sin(a)*k)
    for j in range(len(rows)-1):
        for i in range(n):
            m.face([pt(j,i),pt(j,i+1),pt(j+1,i+1),pt(j+1,i)],tint(c,.82+.18*sin(i*.52+1.1)+.10*cos(i*3.7)))
    for j in (0,len(rows)-1):
        m.face([pt(j,i) for i in range(n)],c)

def visitor():
    m=Shop()
    sweep(m,[(0,1.813,.035,.069,.072),(0,1.68,0,.071,.087),(-.02,1.638,-.029,.145,.105),(-.011,1.56,-.041,.206,.124),(.016,1.38,-.022,.153,.11),(.03,1.204,-.018,.107,.085),(.031,1.132,-.012,.12,.106),(.028,.956,-.045,.178,.138),(.017,.715,-.057,.19,.17),(-.03,.44,-.06,.213,.194),(-.042,.192,-.103,.253,.239),(-.048,.009,-.166,.319,.32)],smoke,54,.087,True)
    # Waterlogged strips sag from the waist to the floor, beyond the core silhouette.
    for j in range(32):
        a=tau*j/32
        end=rnd(-.005,.35)
        pts=[]
        for k in range(12):
            t=k/11
            r=.124+.077*t+.14*t**4
            pts.append((.032-.091*t+r*cos(a)+.018*sin(7*t+j),1.20-(1.2-end)*t,r*sin(a)-.144*t*t))
        for k in range(11):
            def edge(i,s):
                x,y,z=pts[i]
                return x+s*.026*sin(a)*(1-(i/11)**5),y,z-s*.026*cos(a)*(1-(i/11)**5)
            m.face([edge(k,-1),edge(k+1,-1),edge(k+1,1),edge(k,1)],ash if j%3 else night)
    m.ship('gown')
    m=Shop()
    # Chin low, forehead unnaturally high, dark hollow within the parted hair.
    sweep(m,[(0,.306,.015,.012,.012),(0,.28,.014,.102,.105),(0,.227,.024,.138,.136),(0,.138,.046,.134,.129),(0,.086,.071,.114,.105),(0,.02,.084,.063,.065),(0,.01,.084,.022,.021)],'07050e',26)
    m.soft(0,.217,-.018,.31,.286,.322,ash,.92,26,14)
    for s in S:
        for j in range(23):
            u=j/22
            length=rnd(.66,1.16) if j else .56
            w=rnd(.011,.034)
            pts=[]
            for i in range(17):
                t=i/16
                x=s*(.019+.147*(1-(1-min(t*4,1))**2)*(.62+.54*sin(u*pi))+.07*t+.026*t*sin(8*t+u*12)+.024*sin(t*9+j)*t)
                z=.093+.082*sin(min(1,t*3)*pi/2)-.34*u-.12*t+.052*cos(t*6+j)*t
                y=.35-.08*abs(.5-u)-length*t
                pts.append((x,y,z,w*(1-t**3)*(.91+.116*sin(t*12+j))))
            sweep(m,[(x,y,z,max(.0007,r),max(.0007,r*.62)) for x,y,z,r in pts],rng.choice([night,ash,ash,smoke]),6)
        # A few strands crossing one eye
        for j in range(4 if s<0 else 1):
            m.strand([(s*(.012+j*.01+t*.12+.024*sin(t*4)),.315-.42*t,.107+.095*sin(t*3.09)) for t in [i/12 for i in range(13)]],.003+j*.001,night)
    m.ship('head')
    m=Shop()
    for s in S:
        m.oval(s*.048,.001*s,.001,.014,.005,'d2bad9',12)
        m.dot(s*.048,.001*s,.002,.005,'ffedea')
    m.ship('glance')
    m=Shop()
    sweep(m,[(0,.049,0,.03,.04),(0,.007,0,.073,.079),(.03,-.127,-.011,.056,.06),(.055,-.347,-.03,.033,.045),(.072,-.475,-.04,.04,.042)],smoke,16,.035)
    for i in range(6):
        a=tau*i/6
        m.poly([(.07+.036*cos(a)-.018,-.38),(.07+.036*cos(a)+.018,-.38),(.084+.05*cos(a),-.52-.091*cos(i*4)**2)],.033*sin(a)-.041,ash)
    m.ship('sleeve')
    m=Shop()
    sweep(m,[(0,.033,0,.035,.035),(0,-.054,.015,.043,.044),(-.014,-.274,.099,.028,.03),(-.016,-.43,.129,.018,.022),(-.01,-.489,.138,.041,.024),(-.004,-.538,.145,.041,.019)],ash,14)
    for i in range(5):
        x=(i-2)*.017
        length=[.097,.168,.209,.182,.144][i]
        a=-.475 if i==0 else -.516
        sweep(m,[(x-.008,a,.14,.012,.016),(x*1.41,a-.36*length,.166,.01,.01),(x*1.94+.012,a-.79*length,.148,.006,.008),(x*1.72+.002,a-length,.105,.001,.002)],smoke,7)
    m.ship('hand')


ink='1b1022'
wood='53263b'
warm='87404a'
edge='bd6553'
old='b56c48'
brass='e8a75e'
gold='ffda85'
plum='331736'
wine='66254d'
rose='d2416b'
blush='ff95ac'
lilac='c792ed'
bone='ffe9cf'
teal='4193a1'
navy='39304f'

def crescent(m,x,y,z,r,c):
    for j in range(16):
        def pt(i,f):
            a=i*pi/16
            return (x+cos(a)*r,y-r*f*sin(a),z)
        m.face([pt(j,1),pt(j+1,1),pt(j+1,.37),pt(j,.37)],c)

def moth(m,x,y,z,r):
    for s in S:
        for scale,color,dz in [(1,brass,0),(.89,wine,.003)]:
            for verts in [[(0,.01),(.38,.3),(.95,.42),(.86,.04),(.68,-.13),(.12,-.14)],[(.12,-.11),(.67,-.11),(.55,-.38),(.39,-.68),(.38,-.42),(.16,-.32)]]:
                m.poly([(x+r*s*scale*u,y+r*scale*v) for u,v in verts],z+dz,color)
        m.leaf(x+s*.02,y,z+.008,s*r*.66,.26*r,.002,.013,rose)
        m.oval(x+s*.56*r,y+.066*r,z+.015,r*.115,r*.101,gold,12)
        m.oval(x+s*.56*r,y+.066*r,z+.018,r*.067,r*.057,plum,12)
        m.star(x+s*.38*r,y-.23*r,z+.008,r*.083,blush)
        m.strand([(x,y+r*.16,z+.01),(x+s*.14*r,y+r*.36,z+.01),(x+s*.28*r,y+r*.39,z+.01)],.003,old)
    m.oval(x,y-.013,z+.013,r*.087,r*.336,brass)
    m.dot(x,y,z+.017,.014,gold)

def cupboard():
    # The front plane of the carcass is 36 cm ahead of the center.
    m=Shop()
    m.box(0,1.22,-.325,1.24,2.4,.043,plum)
    for i in range(19):
        m.box((i-9)*.063,1.24,-.295,.062,2.29,.02,'522039' if i%2 else '462039')
        for j in range(9):
            if i%2: m.star((i-9)*.063,.31+j*.215,-.281,.012,old)
    for s in S:
        x=.62*s
        m.box(x,1.214,0,.081,2.385,.68,wood)
        for i in range(8):
            m.box(x+.042*s,1.21,(i-3.5)*.078,.012,2.31,.076,wood if i%2 else '472135')
        for y,h in [(.486,.58),(1.557,1.423)]:
            for v in S:
                m.box(x+s*.055,y+v*h*.5,0,.025,.044,.56,warm)
                m.box(x+s*.055,y,.27*v,.025,h,.027,warm)
        m.box(x,1.205,.331,.084,2.35,.069,warm)
        m.box(x,1.2,.37,.022,2.27,.013,old)
        for y in [.11,.23,.73,1.87,2.22,2.322]:
            m.box(x,y,.335,.094,.032,.085,brass if y in [.23,2.22] else edge)
        m.tube((s*.558,2.08,-.063),(s*.593,2.08,-.063),.043,old,12)
        for y in [.204,.63,1.12,1.71,2.19]:
            m.box(s*.574,y,-.27,.019,.035,.073,old)
    for y,w,h,d,c in [(.046,1.387,.087,.735,ink),(.106,1.345,.041,.696,warm),(.134,1.316,.014,.678,brass),(.153,1.29,.029,.66,wood),(2.387,1.33,.056,.719,wood),(2.421,1.374,.014,.728,old)]:
        m.box(0,y,0,w,h,d,c)
    # The east wall already supplies the existing crown, plant and two hat boxes.
    for i in range(-6,7):
        m.star(i*.097,2.388,.364,.017,brass)
    # Oxblood boots, folded knits and hat boxes on the lower shelves.
    for x in [-.455,-.28]:
        m.soft(x,.199,.036,.165,.065,.343,ink,.27)
        m.soft(x,.248,.052,.159,.112,.305,'312034')
        m.lathe(x,-.021,[(.231,.074,ink),(.31,.082,plum),(.451,.073,'332035'),(.48,.082,old),(.493,.081,ink)],14)
        for i in range(5):
            for s in S:m.tube((x+.033*s,.295+i*.031,.064),(x-.033*s,.325+i*.031,.061),.004,brass)
    for i,c in enumerate([wine,navy,rose,plum]):
        y=.206+i*.076
        m.soft(.005,y,.046,.32,.077,.379,c,.25,16,6)
        for j in range(2):m.box(.104+j*.016,y,.237,.006,.057,.004,blush)
    for i,c in enumerate([teal,wine]):
        y=.24+i*.164
        m.box(.366,y,-.016,.332,.142,.461,c)
        m.box(.366,y+.062,-.016,.348,.033,.478,old if i==0 else rose)
        m.frame(.366,y-.015,.219,.119,.062,.011,.009,brass)
        m.box(.366,y-.015,.221,.096,.038,.004,bone)
    m.ship("case")
    m=Shop()
    m.box(.29,1.196,0,.573,2.32,.062,wood)
    for i in range(20):
        x=.022+i*.0279
        m.box(x,1.196,.031,.027,2.28,.005,tint(wood,rnd(.86,1.2)))
    for z in [-1,1]:
        for y,h in [(.424,.652),(1.558,1.525)]:
            m.box(.29,y,z*.034,.471,h,.013,plum if z==1 else '432037')
            for w,dh,c,b,d in [(.508,.021,warm,.028,.037),(.461,-.034,old,.009,.046),(.424,-.087,wine,.021,.045)]:
                m.frame(.29,y,z*d,w,h+dh,.021,b,c)
            for side in S:
                for v in S:
                    m.star(.29+side*.175,y+v*(h*.5-.096),z*.057,.023,brass)
        m.oval(.497,1.147,z*.062,.046,.125,old,16,.008)
        m.oval(.497,1.147,z*.075,.032,.092,ink,16)
        m.tube((.497,1.178,z*.063),(.497,1.178,z*.116),.019,brass)
        m.soft(.497,1.178,z*.119,.062,.067,.062,brass,.84,10,7)
        m.oval(.497,1.178,z*.151,.018,.018,rose,12)
        m.oval(.497,1.103,z*.079,.009,.015,gold,10)
        for y in [.29,1.03,2.119]:
            m.box(.071,y,z*.052,.123,.04,.02,old)
            m.dot(.099,y,z*.063,.011,gold)
    # Lancet and marquetry, on the outer face only.
    for s in S:
        for r,c in [(.184,old),(.164,brass)]:
            p=[(.29+s*r*(1-t*t),1.845+.366*t,.063) for t in [j/16 for j in range(17)]]
            m.strand([(.29+r*s,.932,.063)]+p,.006,c)
        m.strand([(.29+s*.164,.94,.064),(.29+s*.06,1.046,.065),(.29,1.198,.065)],.006,old)
        for i in range(5):
            m.leaf(.29+s*(.021+.027*i),1.055+i*.05,.067,-s*.036,.085,.001,.013,brass)
        m.leaf(.29+s*.036,.396,.061,s*.143,.147,.004,.028,old)
        m.leaf(.29+s*.038,.381,.061,s*.109,-.089,.004,.021,brass)
        for i in range(3):
            m.star(.29+s*(.048+.037*i),1.78+.077*sin(i*4.2+s),.061,.012+.009*(i%2),gold)
    crescent(m,.29,1.987,.064,.09,gold)
    m.star(.29,1.987,.064,.034,blush)
    m.star(.29,.421,.073,.087,brass)
    moth(m,.29,1.544,.07,.158)
    m.ship('north')
    m.verts=[(x,-y,z) for x,y,z in m.verts]
    m.faces=[tuple(reversed(f)) for f in m.faces]
    m.ship('south')


def cloth(m,levels,c,x=0,z=0,folds=5,check=False):
    # Paired front and back panels. Pleats deepen at the hem.
    n=32
    for s in S:
        def pt(i,j):
            y,w,d=levels[j]
            u=2*i/n-1
            t=j/(len(levels)-1)
            wave=.71*cos(pi*folds*u+.76*t+.56*sin(2*pi*u+4*t))+.29*sin(2*pi*u-5*t)
            return (x+u*w+.005*sin(t*4)*t,y+.006*u*u+.006*t*t*wave+.006*t*sin(u*3),z+s*(d*(1-.33*u*u)+(.003+.007*t)*wave))
        for j in range(len(levels)-1):
            for i in range(n):
                shade=.97+.068*sin((2*i/n-1)*pi*folds)
                if check:
                    shade*=.38 if i%9<2 else .89 if i%9>3 else 1.25
                m.face([pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)],tint(c,shade))
        for i in range(n):
            for j in [0,len(levels)-1]:
                a,b=pt(i,j),pt(i+1,j)
                m.face([a,b,(b[0],b[1],z),(a[0],a[1],z)],tint(c,.6))
        for i in [0,n]:
            for j in range(len(levels)-1):
                a,b=pt(i,j),pt(i,j+1)
                m.face([a,b,(b[0],b[1],z),(a[0],a[1],z)],tint(c,.77))
        if check and s==1:
            y=levels[0][0]-.032
            while y>levels[-1][0]+.009:
                j=next(j for j in range(len(levels)-1) if levels[j+1][0]<=y<=levels[j][0])
                h=(y-levels[j][0])/(levels[j+1][0]-levels[j][0])
                for i in range(n):
                    def p(i,dy):
                        a,b=pt(i,j),pt(i,j+1)
                        return (a[0]+(b[0]-a[0])*h,a[1]+(b[1]-a[1])*h+dy,a[2]+(b[2]-a[2])*h+.001)
                    for lo,hi,col in [(-.006,.006,ink),(.009,.011,blush)]:
                        m.face([p(i,lo),p(i,hi),p(i+1,hi),p(i+1,lo)],col)
                y-=.072

def outfits():
    for i,name in enumerate(['pajamas','casual_goth','halloween','potion_witch','mermaid_diver']):
        m=Shop()
        hook=[(.029*cos(a),-.014+.039*sin(a),0) for a in [pi*j/14 for j in range(19)]]
        m.strand([(0,-.109,0),(0,-.063,0)]+hook,.004,brass)
        m.dot(*hook[-1],.005,gold)
        for s in S:
            m.strand([(0,-.088,0),(.043*s,-.096,0),(.102*s,-.14,0),(.092*s,-.182,0),(0,-.182,0)],.009,warm if i%2 else old)
            m.tube((s*.065,-.123,.005),(s*.066,-.221,.008),.004,blush if i==2 else ink)
        m.dot(0,-.088,.003,.012,brass)
        if i in (0,1,3):
            # Collar ribbing, top seams, contrasting hang tags and soft turned cuffs.
            m.strand([(u*.062,-.146-.037*(1-u*u),.046) for u in [j/8 for j in range(-8,9)]],.006,[night,rose,None,plum][i])
        if i==1:
            for s in S:
                m.tube((s*.032,-.489,.06),(s*.074,-.489,.046),.004,rose)
            m.star(-.044,-.392,.058,.016,lilac)
            m.star(.034,-.404,.06,.011,blush)
        if i==3:
            for s in S:
                for j in range(4):
                    m.dot(s*(.077+.006*j),-.654-.006*sin(j),.031,.008,bone)
                m.strand([(s*(.04+.011*sin(j*.47)),-.586-.019*j,.075) for j in range(8)],.007,rose)
        if i==2:
            m.strand([(.07*cos(t),-.582-.094*sin(t),.073) for t in [j*pi/14 for j in range(15)]],.003,brass)
            m.star(0,-.69,.073,.017,gold)
        if i in [0,1,2,3]:
            color=['c52242','272039','3c1738','5a306d'][i]
            if i in (1,2,3):
                skirt=[(-.564,.067,.029),(-.594,.069,.051),(-.72,.087,.052),(-.91,.103,.056),(-.948,.104,.057)]
                if i==3: skirt.extend([(-1.129,.108,.059),(-1.217,.111,.061)])
                cloth(m,skirt,color if i==3 else '9b2042',folds=7,check=i!=3)
            else:
                for s in S:
                    cloth(m,[(-.53,.044,.029),(-.695,.048,.043),(-.879,.042,.038),(-1.066,.04,.031),(-1.09,.041,.03)],'a52440',x=s*.046,folds=2,check=True)
            cloth(m,[(-.193 if i==2 else -.148,.051,.023),(-.18 if i!=2 else -.24,.086,.042),(-.291,.083,.048),(-.392,.073,.041),(-.507,.07 if i==2 else .082,.041),(-.576,.079,.046)],color,folds=3 if i!=2 else 2,check=i==0)
            if i!=2:
                for s in S:
                    hem=[-.57,-.304,0,-.65][i]
                    cloth(m,[(-.156,.012,.028),(-.205,.023,.04),(hem+.045,.015,.033),(hem,.021,.037)],color,x=s*.086,z=-.004,folds=2,check=i==0)
                    m.soft(s*.086,hem+.01,0,.042,.025,.083,[ink,rose,None,lilac][i],.56,10,4)
            if i==0:
                for s in S:
                    m.poly([(s*.04,-.13),(s*.067,-.192),(s*.037,-.207),(0,-.272)],.052,ink)
                for j in range(5):m.dot(0,-.267-j*.064,.061,.006,bone)
            elif i==1:
                m.oval(0,-.318,.058,.047,.064,bone)
                for s in S:
                    m.poly([(s*.046,-.31),(s*.043,-.23),(s*.011,-.27)],.058,bone)
                    m.oval(s*.019,-.315,.06,.012,.017,ink)
                m.star(.034,-.27,.063,.021,rose)
                m.poly([(-.007,-.339),(0,-.351),(.007,-.339)],.06,ink)
                m.box(0,-.57,.063,.16,.036,.008,ink)
                m.frame(0,-.57,.069,.04,.033,.005,.005,brass)
            elif i==2:
                for s in S:
                    for j in range(6):
                        y=-.247-j*.051
                        m.dot(s*.036,y,.058,.007,brass)
                        m.tube((s*.036,y,.061),(-s*.036,y-.051,.061),.004,'ff4b94')
                    m.strand([(s*.072,-.214,.041),(s*.058,-.385,.04),(s*.067,-.564,.049)],.005,rose)
                    m.poly([(s*.068,-.15),(s*.1,-.131),(s*.076,-.055)],.01,rose)
            else:
                for j in range(11):
                    u=(j-5)*.013
                    m.oval(u,-.21+abs(u),.054,.011,.022,bone)
                m.star(0,-.243,.057,.024,brass)
                m.soft(0,-.57,0,.167,.051,.134,rose,.4)
                for s in S:m.leaf(0,-.574,.08,.061*s,.028,0,.023,blush)
                for j in range(7):m.star(.026*(j-3),-1.109+.04*sin(2*j),.077,.014,gold)
        else:
            for s in S:
                m.strand([(s*.067,-.132,0),(s*.076,-.217,.003),(s*.074,-.32,.022)],.007,night)
                m.oval(s*.046,-.363,.032,.047,.066,night,18,.052)
                m.strand([(s*.093,-.357,.035),(s*.071,-.302,.035),(s*.02,-.339,.036),(0,-.379,.033)],.004,'82506c')
                for j in range(6):m.oval(s*(.008+j*.015),-.412,.033,.009,.016,plum,10)
                m.tube((s*.073,-.181,-.026),(s*.082,-.599,-.026),.0028,old)
                m.box(s*.082,-.599,-.011,.019,.046,.033,brass)
                m.tube((s*.083,-.244,.025),(s*.082,-.178,0),.004,rose)
                m.oval(s*.04,-.249,.048,.04,.028,rose)
                m.oval(s*.04,-.249,.05,.031,.019,teal)
            m.tube((-.073,-.394,.012),(.073,-.394,.012),.012,night)
            m.tube((-.074,-.247,.018),(.074,-.247,.018),.009,'fd4190')
            m.strand([(.094,-.154,0),(.094,-.343,0),(.076,-.358,0)],.008,rose)
            cloth(m,[(-.598,.095,.024),(-.661,.085,.028),(-.737,.037,.028),(-.766,.021,.022)],night,folds=3)
            m.star(0,-.617,.036,.015,brass)
        # Small size tabs are sewn to the hanger, not to the moving cloth.
        m.box(0,-.104,.012,.033,.028,.008,ink)
        m.star(0,-.104,.018,.009,[blush,bone,rose,lilac,teal][i])
        m.ship(name)

if __name__=='__main__':
    visitor()
    cupboard()
    outfits()
