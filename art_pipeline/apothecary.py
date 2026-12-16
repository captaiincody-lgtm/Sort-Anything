"""Blender 3.6. Glass and liquid share the same closed profile, scaled in Godot."""
import bpy,sys
from pathlib import Path
from math import pi,tau,sin,cos
sys.path.insert(0,str(Path(__file__).parent))
import alice_room as art
from alice_room import Model,moon,tint,ROOT

art.OUT=ROOT/'assets/models/potions'
bpy.ops.wm.read_factory_settings(use_empty=True)
JET='221935'
IRON='423253'
COPPER='91502f'
GOLD='cc863b'
LIGHT='ffe49c'
BONE='ffdfb0'
RUBY='b22950'
CYAN='62d7ea'


def volume(name,profile,n,xpos,row):
    # Ring heights are measured from the bottom of the flat foot.
    vertices=[]
    faces=[]
    for k,(y,r) in enumerate(profile):
        for j in range(n):
            t=(j+.5)*tau/n
            x,z=cos(t),sin(t)
            if name=='diamond':
                norm=(x**6+z**6)**(1/6)
                x,z=x/norm,z/norm
            vertices.append((r*x,-r*z,y))
            if k:
                a=(k-1)*n+j
                b=(k-1)*n+(j+1)%n
                faces.append((a,a+n,b+n,b))
    faces.extend([tuple(range(n)),tuple(range(len(vertices)-1,len(vertices)-1-n,-1))])
    me=bpy.data.meshes.new('Crystal')
    me.from_pydata(vertices,[],faces)
    me.update()
    for poly in me.polygons:
        poly.use_smooth=n>=16 and poly.loop_total==4
    obj=bpy.data.objects.new('liquid_'+name,me)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    mat=bpy.data.materials.new('Blown glass')
    mat.diffuse_color=(.48,.81,.99,.18)
    mat.blend_method='BLEND'
    me.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=str(art.OUT/(obj.name+'.glb')),use_selection=True,export_animations=False)
    obj.location=(xpos,row,0)


def band(a,y,r,h,c,n=16):
    a.tube((0,y-h/2,0),(0,y+h/2,0),r,c,n)


def jewel(a,x,y,z,r,c):
    for k,m,col in [(1,0,JET),(.83,.08,GOLD),(.64,.14,c)]:
        a.poly([(x,y+r*k),(x+.72*r*k,y),(x,y-r*k),(x-.72*r*k,y)],z+r*m,col,r*.12)
    a.star(x-.09*r,y+.2*r,z+.16*r,.23*r,LIGHT)


def small(name,i,h,base,neck,profile):
    volume(name,profile,16,i*.45,-1)
    a=Model()
    # Copper ferrules, ebony glass foot, hand-cut stopper and colored sealing wax.
    for y,r,d,c in [(base*.38,profile[0][1]*1.06,base*.76,JET),
                    (base*.81,profile[0][1]*1.08,.004,GOLD),
                    (h-.067,neck+.004,.012,IRON),(h-.060,neck+.006,.004,GOLD),
                    (h-.048,neck+.002,.022,COPPER),(h-.04,neck+.007,.009,GOLD),
                    (h-.034,neck+.006,.004,LIGHT),(h-.018,neck*.89,.031,'9a5134'),
                    (h-.009,neck*.92,.015,'c68146'),(h-.002,neck*.82,.004,BONE)]:
        band(a,y,r,d,c,12)
    for j in range(9):
        t=j*tau/9
        x,z=(neck*.93*cos(t),neck*.93*sin(t))
        a.tube((x,h-.006,z),(x,h-.011-.002*(j%3),z),.0015,COPPER,4)
    seal=['e65868','56c7bb','8980ec','e3ac44','ba64b2'][i]
    a.oval(0,h-.051,neck+.009,.015,.017,RUBY,10,.011)
    jewel(a,0,h-.05,neck+.01,.012,seal)
    for s in [-1,1]:
        a.tube((0,h-.055,neck+.009),(s*neck*.94,h-.064,neck*.52),.0025,GOLD,5)
    # Graduated brass ticks, offset to keep the sortable layers readable.
    for j in range(1,i+2):
        y=base+(profile[-3][0]-base)*j/(i+2)
        for (v,r),(w,u) in zip(profile,profile[1:]):
            if v<=y<w:
                R=(r+(u-r)*(y-v)/(w-v))*1.069
                x,z=R*.57,R*.823
                if name=='diamond':z=R
                a.tube((x-.006,y,z+.004),(x+.006,y,z-.003),.0016,LIGHT,4)
                break
    a.publish('vial_'+name).location=(i*.45,-1,0)


small('teardrop',0,.24,.012,.023,[(.011,.046),(.021,.062),(.05,.073),(.075,.072),(.098,.064),(.132,.044),(.162,.025),(.184,.022)])
small('round',1,.30,.020,.026,[(.018,.049),(.031,.065),(.057,.079),(.09,.086),(.128,.08),(.164,.061),(.19,.031),(.246,.024)])
small('cylinder',2,.36,.012,.027,[(.011,.074),(.021,.085),(.044,.083),(.154,.059),(.226,.041),(.253,.025),(.3,.025)])
small('diamond',3,.39,.014,.026,[(.013,.062),(.028,.074),(.216,.074),(.248,.066),(.278,.026),(.336,.024)])
small('tall_urn',4,.47,.042,.024,[(.039,.049),(.054,.067),(.105,.081),(.147,.078),(.191,.052),(.214,.046),(.25,.061),(.28,.064),(.324,.05),(.354,.024),(.416,.022)])


def grand(i,name,n,profile):
    p=[(.123,.115)]+profile+[(.817,.081),(.885,.077)]
    volume(name,p,n,i*.98,1)
    a=Model()
    for y,r,h,c in [(.023,.301,.046,JET),(.05,.297,.01,GOLD),(.068,.265,.029,IRON),
                     (.09,.234,.018,COPPER),(.103,.217,.012,LIGHT),(.119,.146,.028,IRON),
                     (.133,.141,.01,GOLD),(.823,.108,.048,JET),(.799,.115,.009,GOLD),
                     (.832,.111,.009,COPPER),(.85,.121,.018,GOLD),(.865,.137,.012,LIGHT),
                     (.88,.117,.018,IRON),(.904,.085,.036,COPPER),(.923,.082,.012,GOLD)]:
        band(a,y,r,h,c,24)
    # Recessed ebonized plinth face with brass corner caps and inlaid sunburst.
    for y,w,c in [(-.026,.928,JET),(-.074,.922,COPPER),(-.115,.922,JET),(-.755,.93,JET),(-.805,.932,COPPER)]:
        a.box(0,y,0,w,.048,w,c)
    a.box(0,-.427,.464,.798,.58,.022,JET)
    a.frame(0,-.427,.481,.762,.549,.021,.018,COPPER)
    a.frame(0,-.427,.486,.719,.505,.013,.007,GOLD)
    a.oval(0,-.427,.492,.164,.164,IRON,32)
    for j in range(12):
        t=tau*j/12
        a.poly([(r*cos(t+k),-.427+r*sin(t+k)) for k,r in [(-.16,.087),(0,.19 if j%3==0 else .14),(.16,.087)]],.496,GOLD)
    a.oval(0,-.427,.498,.094,.094,COPPER)
    a.oval(0,-.427,.5,.082,.082,JET)
    for s in [-1,1]:
        a.box(s*.415,-.427,.465,.062,.609,.05,IRON)
        a.box(s*.415,-.427,.493,.016,.602,.012,GOLD)
        for b in [-1,1]:a.star(s*.294,-.427+b*.176,.492,.041,GOLD)
    for j in range(16):
        t=j*tau/16
        a.tube((.258*cos(t),.072,.258*sin(t)),(.201*cos(t),.111,.201*sin(t)),.008,GOLD)
    # Enameled openwork finials, open sides and a unique crest on each pedestal.
    gem=['ee526f','69dfae','88b5fa','b87bfa','ffb83d','fd88b5',CYAN,'b2a6e4'][i]
    jewel(a,0,-.427,.51,.067,gem)
    jewel(a,0,.064,.303,.056,gem)
    jewel(a,0,.82,.116,.05,gem)
    for s in [-1,1]:
        a.strand([(s*.094,.847,.027),(s*.124,.787,.049),(s*.139,.751,.068)],.012,GOLD)
        a.strand([(s*.176,.11,0),(s*.258,.166,0),(s*.292,.277,0)],.018,COPPER)
        jewel(a,s*.291,.282,.017,.038,gem)
        if i in [0,1,2,5,7]:
            pts=[(.107,.837),(.233,.804),(.349,.729),(.391,.585),(.356,.49),(.29,.445)]
            if i==0:pts=[(.063,.704),(.201,.812),(.326,.788),(.407,.689),(.388,.547),(.255,.325),(.064,.167)]
            if i==2:pts=[(.17,.902),(.309,.774),(.38,.566),(.331,.345),(.221,.193),(.069,.118)]
            if i==5:
                for j in range(4):
                    y=.434+.079*j
                    a.poly([(s*.229,y),(s*(.372+j*.025),y+.128),(s*(.345+j*.022),y+.03),(s*.217,y-.065)],.023,GOLD,.042)
                    a.poly([(s*.237,y),(s*(.36+j*.025),y+.106),(s*.274,y-.008)],.026,IRON)
            if i==7:pts=[(.094,.792),(.228,.803),(.341,.717),(.354,.519),(.291,.41),(.208,.344),(.185,.163)]
            a.strand([(s*x,y,.009) for x,y in pts],.023,GOLD)
            a.strand([(s*(x+.016),y,.014) for x,y in pts],.009,LIGHT)
        if i in [3,6]:
            for j in range(2):
                x=s*(.273+j*.064)
                y=.837-j*.184
                a.tube((x*.68,.119,0),(x,y,0),.024,IRON)
                a.tube((x*.68,.119,.024),(x,y,.024),.007,GOLD)
                jewel(a,x,y,.03,.072,gem)
    if i==3:
        for s in [-1,1]:
            a.strand([(s*.229,.635,.022),(s*.151,.771,.084),(0,.883,.106)],.009,LIGHT)
            a.star(s*.148,.766,.104,.033,LIGHT)
    if i==6:
        for s in [-1,1]:
            for y in [.298,.578]:
                a.strand([(s*.265,y+.062,.157),(s*.215,y,.186),(s*.155,y-.072,.258)],.009,CYAN)
    if i==1:
        pts=[(.303*cos(t*.19),.171+t*.0128,.303*sin(t*.19)) for t in range(46)]
        a.strand(pts,.019,GOLD)
        a.strand([(x,y+.012,z) for x,y,z in pts],.009,IRON)
        x,y,z=pts[-1]
        a.oval(x,y,z+.04,.061,.035,GOLD,12,.072)
        a.oval(x-.027,y+.007,z+.041,.012,.013,JET)
    if i==4:
        for j in range(20):
            t=j*tau/20
            R=.435 if j%2 else .374
            a.poly([(r*cos(u),.481+r*sin(u)) for u,r in [(t-.112,.269),(t,R),(t+.112,.269)]],.004,GOLD,.026)
            a.star(.34*cos(t),.481+.34*sin(t),.008,.025,LIGHT)
    if i==7:
        for s in [-1,1]:
            a.oval(s*.112,.588,.299,.093,.103,IRON,12,.052)
            a.oval(s*.112,.588,.302,.074,.081,JET,12)
            a.star(s*.112,.594,.305,.042,gem)
        a.poly([(-.035,.396),(0,.48),(.035,.396)],.279,COPPER)
        for j in range(-3,4):a.box(j*.045,.247,.181,.034,.086,.039,BONE)
    if i==2:
        moon(a,0,.987,.043,.099,LIGHT)
        a.star(.052,1.01,.044,.036,CYAN)
    elif i==0:
        for s in [-1,1]:a.oval(s*.035,1.001,.04,.047,.043,gem,16,.075)
        a.poly([(-.079,.997),(0,.919),(.079,.997)],.041,gem,.08)
        a.star(-.032,1.015,.044,.022,LIGHT)
    else:
        jewel(a,0,.99,.036,.078,gem)
        jewel(a,0,.99,-.005,.078,gem)
    a.publish('giant_vial_'+name).location=(i*.98,1,0)


grand(0,'heart',24,[(.216,.148),(.397,.268),(.578,.309),(.684,.28),(.75,.201)])
grand(1,'serpent',24,[(.198,.209),(.33,.259),(.491,.233),(.594,.211),(.687,.235),(.754,.209)])
grand(2,'crescent',24,[(.188,.164),(.259,.221),(.389,.266),(.488,.261),(.63,.19),(.734,.118)])
grand(3,'spire',10,[(.187,.254),(.58,.239),(.691,.173),(.754,.123)])
grand(4,'sunburst',28,[(.174,.151),(.259,.232),(.375,.286),(.478,.303),(.595,.281),(.687,.231),(.761,.14)])
grand(5,'chalice',20,[(.195,.133),(.314,.149),(.452,.244),(.632,.299),(.703,.265),(.747,.203)])
grand(6,'prism',6,[(.246,.294),(.663,.294),(.766,.19)])
grand(7,'skull',16,[(.213,.164),(.361,.191),(.466,.284),(.622,.297),(.718,.268),(.79,.149)])
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender_src/apothecary.blend'),compress=True)
