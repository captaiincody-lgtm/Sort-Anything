"""The Midnight Sweet Shop. Run Blender 3.6 in background with -P art_pipeline/hallows.py.
All dimensions are in metres, Y up with local +Z facing the room.
"""
from math import sin,cos,tau,pi,sqrt
from pathlib import Path
from random import Random
import bpy,sys
sys.path.insert(0,str(Path(__file__).parent))
from hearth import Kit,ROOT,tint

OUT=ROOT/'assets/models/hallows'
OUT.mkdir(exist_ok=True)
rng=Random(3110)
rnd=rng.uniform
pick=rng.choice
ink='180f26'
night='211735'
coal='100d1d'
plum='512349'
wine='842548'
red='ce3946'
pump='fb792a'
flame='ffed92'
honey='ffb53d'
gold='efac60'
brass='af6342'
dark='331930'
wood='653047'
oak='b7653c'
walnut='864142'
teal='23626a'
mint='54b9ab'
ice='bafff4'
rose='f06390'
pale='ffd5a6'
shell='ffe6ba'
ivory='ffefdb'
purple='824da8'
lilac='c59bdf'
sage='86bc72'


class Shop(Kit):
    def ship(self,name,smooth_faces=()):
        me=bpy.data.meshes.new(name)
        me.from_pydata(self.verts,[],self.faces)
        me.update()
        assert not me.validate(),name
        col=me.color_attributes.new(name='Enamel',type='BYTE_COLOR',domain='CORNER')
        lut={}
        for face,c in zip(me.polygons,self.colors):
            if c not in lut:lut[c]=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1.,)
            for i in face.loop_indices:col.data[i].color=lut[c]
        if smooth_faces:
            # Join only the sculpted surface. Preserve flat facets on inlays and trim.
            import bmesh
            bm=bmesh.new()
            bm.from_mesh(me)
            bm.faces.ensure_lookup_table()
            verts=set()
            for i in smooth_faces:
                bm.faces[i].smooth=True
                verts.update(bm.faces[i].verts)
            bmesh.ops.remove_doubles(bm,verts=list(verts),dist=.00001)
            bm.to_mesh(me)
            bm.free()
            me.update()
        obj=bpy.data.objects.new(name,me)
        bpy.context.collection.objects.link(obj)
        mat=bpy.data.materials.new(name)
        mat.use_nodes=True
        mat.use_backface_culling=False
        tree=mat.node_tree
        node=tree.nodes.new('ShaderNodeVertexColor')
        node.layer_name='Enamel'
        tree.links.new(node.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
        me.materials.append(mat)
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),use_selection=True,export_colors=True,export_animations=False)
        i=len(bpy.context.scene.objects)-1
        obj.location=(16*(i%6),16*(i//6),0)
        print('ASSET',name,len(me.polygons))

    def dot(self,x,y,z,r,c):
        self.soft(x,y,z,r*2,r*2,r*2,c,1,7,4)

    def crest(self,x,y,z,w,h,c):
        self.poly([(x-w,y),(x-w*.81,y+h*.62),(x,y+h),(x+w*.81,y+h*.62),(x+w,y)],z,c)

    def bat(self,x,y,z,w,c=ink):
        for s in [-1,1]:
            self.poly([(x+w*s*a,y+w*b) for a,b in [(0,.01),(.16,.27),(.4,.18),(.69,.33),(1,.29),(.81,.049),(.84,-.112),(.59,-.049),(.432,-.224),(.26,-.154),(0,-.32)]],z,c)
        self.oval(x,y,z+.002,.16*w,.194*w,c,10)
        for s in [-1,1]:self.oval(x+s*w*.082,y,z+.004,.026*w,.034*w,flame,6)

    def pumpkin(self,x,y,z,r,face=True):
        for j in range(9):
            t=tau*j/9
            self.soft(x+sin(t)*r*.537,y+.75*r,z+cos(t)*r*.537,.96*r,1.49*r,1.01*r,pump if j%2 else 'ec5817',.83,9,7)
        self.strand([(x,y+r*1.36,z),(x+r*.08,y+r*1.71,z),(x+r*.27,y+r*1.78,z)],.113*r,jade)
        self.leaf(x,y+1.58*r,z,-.57*r,-.116*r,.218*r,.201*r,sage)
        if not face:return
        for side in [-1,1]:
            self.poly([(x+u*r*side,y+r*v) for u,v in [(.11,.848),(.57,.85),(.415,1.195)]],z+r*.993,flame,.175*r)
        self.poly([(x+r*u,y+r*v) for u,v in [(-.68,.737),(-.36,.582),(-.23,.576),(-.23,.461),(-.1,.46),(-.1,.551),(.4,.574),(.68,.737),(.431,.369),(.247,.302),(.24,.422),(.114,.402),(.114,.284),(-.276,.307),(-.5,.409)]],z+r*1.034,flame,.154*r)

    def taper(self,x,y,z,h,c=ivory):
        self.disc(x,y+h*.44,z,h*.143,h*.88,c,9)
        self.disc(x,y+h*.873,z,h*.158,h*.048,pale,9)
        self.soft(x,y+h*1.073,z,h*.199,h*.359,h*.199,flame,.93,7,4)

    def book(self,x,y,z,w,h,d,c):
        self.box(x,y+h*.5,z,w*.87,h*.98,d,pale)
        for s in [-1,1]:self.box(x+s*w*.456,y+h*.5,z,.111*w,h,d*1.08,c)
        self.box(x,y+h*.5,z+d*.516,w,h,d*.109,c)
        for t in [.156,.77,.85]:self.box(x,y+h*t,z+d*.58,w*.96,h*.026,.006,gold)

    def drawer(self,x,y,z,w,h,c=wood):
        self.box(x,y,z,w,h,.04,c)
        self.frame(x,y,z+.022,w*.927,h*.78,.016,.019,brass)
        self.box(x,y,z+.039,w*.165,h*.237,.035,dark)
        self.oval(x,y,z+.069,h*.11,h*.094,gold,12,.04)

    def curl(self,x,y,z,w,angle,c,r=.014):
        self.strand([(x+angle*w*(.38+.58*j/16)*cos(j*pi/10),y+w*(.38+.58*j/16)*sin(j*pi/10),z) for j in range(18)],r,c)


jade='477c55'


def walls(name,span,gaps):
    a=Shop()
    half=span*.5
    for y,h,d,c in [(4.328,.134,.187,dark),(4.278,.058,.164,brass),(4.204,.093,.137,wood),(4.144,.021,.145,gold),(4.099,.072,.086,dark),(4.04,.024,.076,brass)]:
        a.box(0,y,d*.5,span,h,d,c)
    for j in range(round(span/.237)):
        a.box(-half+.12+j*.237,4.207,.155,.087,.076,.043,walnut)
    last=-half
    for l,hole in gaps+[(half,0)]:
        right=l-hole
        width=right-last
        x=last+width/2
        for y,h,d,c in [(.056,.108,.095,dark),(.112,.034,.091,brass),(.155,.063,.067,wood),(.512,.654,.022,dark),(.841,.063,.067,wood),(.883,.036,.085,brass),(.925,.057,.092,dark),(.956,.016,.087,gold)]:
            a.box(x,y,d/2,width,h,d,c)
        n=max(1,round(width/.69))
        w=width/n
        for j in range(n):
            u=last+w*(j+.5)
            a.box(u,.51,.028,w-.035,.632,.023,'59253d')
            a.frame(u,.51,.043,w-.082,.549,.021,.024,walnut)
            a.box(u,.511,.046,w-.164,.446,.017,wood)
            a.poly([(u,.386),(u+.064,.51),(u,.634),(u-.064,.51)],.06,brass)
            a.star(u,.51,.063,.055,gold)
        last=l+hole
    a.ship(name)


def pumpkin_lights():
    a=Shop()
    for j in range(4):
        def line(t):
            return (-6.664+3.332*(j+t),3.973-.468*4*t*(1-t),.212)
        a.strand([line(i/22) for i in range(23)],.012,ink)
        for i in range(9):
            x,y,z=line((i+.5)/9)
            a.disc(x,y-.041,z,.026,.083,brass,7)
            if i%3==1:a.pumpkin(x,y-.239,z,.104)
            else:
                a.soft(x,y-.128,z,.095,.152,.095,[ice,flame,'ff91a9',flame][(i+j)%4],.93,8,5)
    a.ship("festoon")
    a=Shop()
    a.lathe(0,0,[(0,.29,night),(-.067,.269,gold),(-.105,.186,wood),(-.176,.097,brass),(-.652,.041,night),(-.73,.14,gold),(-.823,.08,wood),(-1.01,.006,brass)],18)
    for radius,y,c in [(.337,-.42,brass),(.79,-.801,gold),(.793,-.855,ink),(.784,-.91,brass)]:
        a.ring(0,y,0,radius,radius,.024,c,1)
    for j in range(10):
        t=j*tau/10
        s,b=sin(t),cos(t)
        a.strand([(s*d,h,b*d) for d,h in [(.072,-.108),(.34,-.421),(.791,-.812),(.952,-.951),(1.074,-.847),(1.074,-.759)]],.025,ink)
        a.disc(s*1.074,-.762,b*1.074,.104,.049,brass,10)
        a.taper(1.074*s,-.748,b*1.074,.294)
        a.strand([(.79*s,-.87,.79*b),(.79*s,-1.023,.79*b)],.009,gold)
        a.soft(.79*s,-1.054,.79*b,.092,.197,.092,ice,1,6,4)
    a.pumpkin(0,-1.136,0,.356)
    a.ship('chandelier')


def cabinet():
    a=Shop()
    for j in range(3):
        x=(j-1)*2.12
        a.box(x,1.821,-.305,2.02,2.331,.076,'1b3345')
        for k in range(11):a.box(x+(k-5)*.18,1.806,-.253,.012,2.289,.021,'345467')
        for y in [.68,1.44,2.20]:
            a.box(x,y+.296,-.232,1.916,.584,.023,'1b3441')
            a.frame(x,y+.302,-.213,1.87,.577,.012,.015,brass)
            for q in range(15):
                a.box(x+(q-7)*.123,y+.301,-.216,.009,.554,.006,'295163')
            a.star(x,y+.309,-.198,.099,brass)
            a.star(x,y+.309,-.19,.055,honey)
            for u in [-.465,.465]:
                a.disc(x+u,y+.002,.088,.293,.006,brass,24)
                a.disc(x+u,y+.006,.088,.267,.004,ink,24)
        for k in range(3):
            for t in range(2):
                a.drawer(x+(k-1)*.646,.231+t*.242,.42,.624,.221)
        a.crest(x,3.03,.011,1.04,.677,brass)
        a.crest(x,3.03,.018,.981,.61,wood)
        a.crest(x,3.03,.028,.835,.528,night)
        a.bat(x,3.278,.053,.525,ink)
        for s in [-1,1]:
            a.curl(x+.76*s,3.16,.088,.174,s,gold)
            a.taper(x+.773*s,3.056,.321,.233)
        a.pumpkin(x,3.053,.289,.296 if j==1 else .23)
    for y in [.68,1.44,2.20,3.03]:
        for h,d,c in [(-.047,.077,wood),(-.009,.019,gold),(-.086,.021,brass)]:
            a.box(0,y+h,.411,6.52,d,.067,c)
    for x in [-3.18,-1.06,1.06,3.18]:
        a.box(x,1.542,.426,.156,2.84,.102,walnut)
        a.box(x,1.62,.485,.085,2.46,.032,wood)
        for h in [.141,.666,1.432,2.199,2.934]:
            a.box(x,h,.452,.222,.078,.149,brass)
            a.box(x,h+.036,.459,.236,.024,.151,gold)
        a.soft(x,3.146,.37,.216,.294,.211,gold,.88,8,6)
    a.box(0,.085,.416,6.55,.126,.125,dark)
    a.ship("cabinet")
    a=Shop()
    a.lathe(0,0,[(.003,.173,ink),(.02,.201,brass),(.048,.206,gold),(.058,.191,wood),
               (.095,.213,night),(.389,.213,night),(.443,.204,night),(.481,.167,night),(.505,.157,night),(.52,.171,night),(.544,.173,night),(.545,.152,night)],32)
    a.ship("jar")
    a=Shop()
    for y,r,h,c in [(.022,.192,.026,brass),(.04,.194,.012,gold),(.487,.174,.019,brass),(.503,.179,.014,gold),(.533,.175,.012,pale)]:
        a.disc(0,y,0,r,h,c,24) if y<.044 else a.ring(0,y,0,r,r,h/2,c,1)
    for s in [-1,1]:
        a.oval(s*.178,.308,.126,.007,.082,ice,9)
        a.oval(s*.178,.412,.119,.008,.014,ivory,7)
    a.ship("jar_gilding")
    a=Shop()
    a.disc(0,.026,0,.185,.048,brass,24)
    a.disc(0,.055,0,.174,.019,gold,24)
    a.disc(0,.071,0,.135,.022,wood,24)
    a.soft(0,.093,0,.083,.068,.083,honey,1,9,6)
    a.ship("lid")


def bags():
    for i,(name,base,trim,thread) in enumerate([
        ('pumpkin','df5a1d',ink,honey),('witch','573590',mint,ice),('ghost','f2d6ba',wine,rose),
        ('stripe','9d2143',pale,honey),('bat','302047',purple,lilac)]):
        a=Shop()
        n=48
        def rim(j,y,r):
            t=j*tau/n
            rr=r*(1+.027*sin(8*t+.41*y)+.022*cos(5*t+y))
            return (rr*sin(t),y+.028*y*sin(5*t+.47),rr*cos(t))
        rings=[(.008,.337,ink),(.049,.431,trim),(.143,.493,base),(.42,.526,base),(.669,.501,base),
               (.768,.487,base),(.797,.531,trim),(.854,.534,trim),(.89,.526,thread),(.914,.498,trim),(.884,.461,trim),(.13,.425,dark)]
        for k,((y,r,_),(h,b,c)) in enumerate(zip(rings,rings[1:])):
            for j in range(n):
                color=pale if i==3 and j%4<2 and c==base else c
                a.face([rim(j,y,r),rim(j,h,b),rim(j+1,h,b),rim(j+1,y,r)],tint(color,[1,.946,.87,.933,1,1][j%6]))
        a.disc(0,.107,0,.43,.02,ink)
        for j in range(24):
            u,v=rim(j*2,.83,.542),rim(j*2+1,.83,.542)
            a.tube(u,v,.009,thread,4)
        for side in [-1,1]:
            a.strand([(.334*cos(k*pi/16),.763+.356*sin(k*pi/16),side*(.396+.04*sin(k*pi/16))) for k in range(17)],.024,trim)
            for x in [-.337,.337]:a.dot(x,.741,side*.398,.044,gold)
            b=Shop()
            b.oval(0,.457,.539,.327,.296,trim,24,.137)
            b.oval(0,.457,.547,.302,.269,thread,24)
            b.oval(0,.457,.551,.289,.256,base if i!=3 else wine,24)
            if i==0:
                for s in [-1,1]:b.poly([(s*.038,.473),(s*.196,.486),(s*.147,.603)],.563,ink)
                b.poly([(-.208,.43),(-.079,.381),(-.068,.334),(-.022,.334),(-.019,.38),(.125,.38),(.216,.447),(.115,.292),(-.11,.292)],.562,ink)
            elif i==1:
                b.poly([(-.193,.391),(-.073,.633),(.121,.691),(.056,.616),(.161,.377)],.563,ink)
                b.oval(0,.372,.567,.247,.045,ink)
                b.poly([(-.16,.414),(.133,.414),(.116,.472),(-.136,.472)],.569,mint)
                b.star(-.02,.447,.573,.066,honey)
            elif i==2:
                for s in [-1,1]:
                    b.oval(.11*s,.512,.56,.06,.079,ink)
                    b.oval(.11*s-.016,.533,.563,.019,.019,ivory)
                    b.oval(.18*s,.418,.565,.048,.026,rose)
                b.oval(0,.369,.566,.046,.06,ink)
            elif i==3:
                for s in [-1,1]:b.poly([(.069*s,.453),(.225*s,.55),(.201*s,.444),(.239*s,.362)],.562,honey)
                b.oval(0,.457,.568,.115,.112,pale)
                b.star(0,.457,.572,.09,red)
            else:
                b.oval(0,.46,.559,.181,.181,lilac)
                b.bat(0,.455,.577,.264)
            for x in [-.215,.215]:b.star(x,.59,.579,.036,gold)
            a.place(b,0,0,0,0 if side>0 else 180)
        a.ship('bag_'+name)

def burrows():
    # The portal is open all the way through. A tiny nameplate above each keystone
    # and different coloured enamel on the jambs help identify the three residents.
    for i,tone in enumerate([wine,'bd592a',teal]):
        a=Shop()
        for side in [-1,1]:
            x=side*.158
            for w,h,y,z,c in [(.058,.224,.112,.034,wood),(.078,.024,.015,.04,brass),(.069,.026,.204,.041,gold),(.012,.155,.115,.059,tone)]:
                a.box(x,y,z,w,h,z*.8,c)
            a.taper(side*.242,.014,.114,.074)
            a.disc(side*.242,.009,.114,.026,.017,brass,12)
            a.pumpkin(side*.312,0,.117,.054)
        for j in range(15):
            def pt(k,r):
                ang=pi*k/15
                return (cos(ang)*r,.213+sin(ang)*r*.737)
            a.poly([pt(j,.129),pt(j,.19),pt(j+1,.19),pt(j+1,.129)],.065,brass if j%2 else walnut,.074)
            a.tube((*pt(j,.13),.067),(*pt(j+1,.13),.067),.005,gold,5)
        a.box(0,.381,.038,.327,.09,.048,brass)
        a.box(0,.381,.064,.314,.078,.009,tone)
        for x in [-.134,.134]:a.star(x,.381,.073,.018,flame)
        a.box(0,.321,.038,.038,.059,.081,gold)
        a.box(0,.003,.142,.283,.005,.157,tone)
        a.box(0,.006,.204,.271,.002,.013,gold)
        a.ship('entry_'+str(i))

        a=Shop()
        # Back wall at -.63. The miniature rooms use a walnut bed, a cotton reel
        # and a cheese wedge, with shelves at rat scale.
        for x in [-.54,-.271,0,.271,.54]:
            a.box(x,.423,-.608,.031,.846,.035,dark)
        for y,c in [(.038,wood),(.076,brass),(.516,wood),(.777,wood),(.806,brass)]:
            a.box(0,y,-.602,1.164,.029,.052,c)
            for s in [-1,1]:a.box(.551*s,y,0,.033,.029,1.3,c)
        a.box(0,.345,-.581,.973,.231,.024,dark)
        a.frame(0,.345,-.563,.965,.22,.016,.015,brass)
        a.box(0,.345,-.561,.925,.191,.008,'c78459')
        a.box(0,.539,-.535,1.04,.038,.167,wood)
        a.box(0,.556,-.454,1.04,.011,.015,brass)
        a.box(0,.002,0,.75,.004,.787,tone)
        for s in [-1,1]:
            a.box(s*.348,.005,0,.013,.002,.744,gold)
            a.box(0,.005,s*.364,.713,.002,.014,gold)
        for t,w,c in [(.016,.105,brass),(.081,.076,tone),(.153,.111,wood),(.17,.116,brass)]:
            a.disc(.26,t,-.222,w,.027 if t!=.081 else .122,c,18)
        for j in range(7):a.disc(.26,.04+j*.015,-.222,.079,.007,rose if i==0 else pale)
        a.taper(.285,.184,-.251,.106)
        a.poly([(.192,.186),(.274,.186),(.221,.241)],-.144,honey,.066)
        for x,y in [(.216,.195),(.237,.207)]:a.oval(x,y,-.143,.006,.006,brass,6)
        a.soft(-.389,.066,-.211,.297,.131,.499,wood,.47)
        a.soft(-.389,.139,-.211,.275,.079,.479,pale,.49)
        a.soft(-.39,.177,-.382,.241,.088,.133,ivory,.52)
        a.soft(-.392,.163,-.132,.304,.098,.309,tone,.52)
        for j in range(5):
            a.box(-.388,.212,-.236+j*.048,.266,.003,.008,gold)
        a.pumpkin(.424,.011,-.379,.07)
        a.bat(-.392,.426,-.532,.072)
        if i==0:
            for j in range(8):a.book(-.435+j*.06,.559,-.528,.056,rnd(.084,.17),.098,pick([wine,plum,teal,ink]))
            for x in [.19,.247,.322]:a.taper(x,.558,-.537,rnd(.07,.151))
            a.bat(.197,.689,-.58,.13)
        elif i==1:
            for j in range(6):
                x=-.389+.156*j
                a.soft(x,.619,-.537,.124,.127,.126,pick([red,rose,pump,teal,honey]),.5)
                a.disc(x,.696,-.537,.055,.026,ivory)
                a.oval(x,.622,-.464,.036,.033,shell,10)
                a.star(x,.622,-.459,.022,wine)
            for j in range(3):a.disc(.376,.025+j*.014,.065,.073,.013,oak)
        else:
            for j in range(5):
                x=-.367+.179*j
                a.soft(x,.606,-.529,.108,.101,.109,pick([teal,rose,purple]),1,10,6)
                a.disc(x,.663,-.529,.023,.055,gold)
                a.dot(x,.696,-.529,.021,ice)
            a.ring(.175,.008,.161,.033,.033,.007,brass,1)
            a.box(.24,.009,.158,.089,.014,.015,gold)
            a.box(.267,.01,.175,.024,.013,.029,gold)
        for s in [-1,1]:
            a.tube((s*.51,.71,-.451),(s*.51,.71,.473),.009,brass)
            for j in range(6):a.dot(s*.51,.701,-.419+.17*j,.024,flame)
        a.ship('den_'+str(i))


def autumn():
    a=Shop()
    for s in [-1,1]:
        x=1.083*s
        a.box(x,.973,-.038,.17,2.107,.238,wood)
        for k in [-1,1]:a.box(x+k*.069,1.021,.104,.033,2.034,.065,brass)
        for y in [.042,1.801,2.027]:
            a.box(x,y,.056,.298,.089,.267,dark)
            a.box(x,y+.048,.066,.289,.016,.271,gold)
        for j in range(8):
            for k in range(10):
                def drape(u,v):
                    t=v/10
                    return (s*(.673+.097*u+.399*sin(t*pi)),2.069-t*(2.026+.052*cos(u*2.32)),.208+.113*sin(u*1.52))
                a.face([drape(j,k),drape(j+1,k),drape(j+1,k+1),drape(j,k+1)], [wine,'b13551',wine,'641c40'][j%4])
            a.tube(drape(j,10),drape(j+1,10),.019,gold)
        a.box(1.453*s,1.084,.22,.764,.087,.216,brass)
        a.dot(s*1.115,1.079,.36,.081,gold)
        a.pumpkin(.842*s,.018,.276,.182)
        a.taper(.625*s,.02,.352,.207)
    for y,h,w,c in [(2.017,.178,3.197,wood),(2.139,.066,3.28,gold),(2.2,.085,3.31,dark),(-.064,.132,2.46,wood),(-.031,.039,2.533,brass)]:
        a.box(0,y,.083,w,h,.386 if y>0 else .776,c)
    a.bat(0,2.067,.308,.431)
    for s in [-1,1]:a.star(.602*s,2.063,.306,.089,flame)
    a.ship('valance')

    a=Shop()
    for j in range(15):
        x=(j-7)*1.312
        y=rnd(.327,1.573)
        z=rnd(-12.21,-10.039)
        c=pick(['251742','3d235a','37193b'])
        a.box(x,(y-1.2)/2,z,1.234,y+1.2,.736,c)
        a.poly([(x-.75,y),(x+rnd(-.52,.52),y+rnd(.86,1.84)),(x+.75,y)],z+.412,night,.862)
        a.box(x+.368,y+.526,z,.196,.991,.28,ink)
        for u in [-.366,0,.366]:
            for h in [.362,1.101]:
                a.box(x+u,y-h,z+.389,.213,.431,.031,ink)
                a.box(x+u,y-h,z+.409,.136,.333,.021,pick([honey,flame,plum,night]))
                a.box(x+u,y-h,z+.424,.171,.023,.021,ink)
    for s in [-1,1]:
        def limb(p,q,w,n):
            x,y,z=p
            a.tube(p,q,w,ink,7)
            if not n:return
            for t in [-1,1]:
                b=rnd(.36,1.48)*t
                a0=.71**(4-n)
                limb(q,(q[0]+b*a0,q[1]+rnd(.54,1.59)*a0,q[2]+rnd(-.44,.44)),w*.601,n-1)
        limb((s*2.86,-1.12,-7.89),(s*2.31,1.43,-7.98),.216,4)
        a.pumpkin(s*1.399,-.899,-2.347,.319)
        a.pumpkin(s*1.033,-.899,-2.537,.217)
        # Closed side rails hide the backs of the two miniature rooms.
        a.box(1.814*s,-.397,-1.441,.122,1.008,2.68,dark)
        for y,c in [(-.852,brass),(-.727,wood),(-.113,walnut),(.077,wood),(.134,brass)]:
            a.box(1.815*s,y,-1.45,.186,.072,2.741,c)
        for k in range(5):
            z=-.404-k*.517
            a.box(1.749*s,-.413,z,.048,.503,.451,walnut)
            a.box(1.727*s,-.413,z,.033,.436,.388,wine)
            a.dot(1.705*s,-.413,z,.058,gold)
            a.box(1.811*s,.207,z,.113,.145,.123,wood)
            a.dot(1.811*s,.282,z,.071,gold)
        for x in [1.81,1.02]:
            for y in [-.817,-.219,1.88,2.19,2.313]:
                a.box(s*x,y,-2.78,.218,.064,.218,brass)
        for k in range(11):
            a.box(s*(k+.5)*.17,-.898,-1.521,.164,.011,2.744,wood if k%3 else dark)
        a.strand([(s*1.46,2.441,-1.828),(s*1.46,1.53,-1.828)],.02,ink)
        a.lathe(1.46*s,-1.828,[(1.23,.137,ink),(1.28,.153,gold),(1.588,.143,flame),(1.62,.205,ink),(1.79,.041,wood)],8)
    a.ship('street')


def curiosity():
    a=Shop()
    for y,w,c in [(.064,.951,dark),(.126,.905,brass),(.617,.964,wood),(.66,1.047,brass)]:
        a.box(0,y,0,w,.079,.708,c)
    a.box(0,.376,0,.864,.491,.638,wood)
    a.frame(0,.37,.321,.79,.36,.038,.035,dark)
    a.box(0,.367,.329,.724,.312,.033,ink)
    for k in range(7):a.book(-.282+.094*k,.221,.278,.085,rnd(.174,.283),.235,pick([red,mint,plum,purple,wood]))
    a.soft(0,1.,0,.907,.653,.581,ink,.33)
    a.soft(0,.994,.217,.852,.568,.141,walnut,.32)
    a.frame(-.067,.989,.285,.57,.492,.045,.041,ink)
    for j in range(10):a.box(.301,.833+.017*j,.296,.143,.009,.02,ink)
    for y in [1.056,1.179]:
        a.oval(.301,y,.327,.051,.051,brass,12,.059)
        a.box(.301,y,.334,.014,.076,.014,gold)
    a.dot(.299,.767,.304,.016,flame)
    a.soft(0,1.333,0,.221,.081,.146,wood,.6)
    for s in [-1,1]:
        a.tube((0,1.336,0),(s*.318,1.688,0),.011,lilac)
        a.dot(s*.318,1.688,0,.023,ivory)
    a.ship('television')
    a=Shop()
    a.soft(0,0,0,.473,.681,.231,wine,.431)
    a.soft(0,0,.084,.432,.625,.178,red,.411)
    a.oval(0,-.044,.195,.171,.17,dark,24,.036)
    a.oval(0,-.044,.201,.149,.149,gold,24,.018)
    a.oval(0,-.044,.205,.084,.083,ink,18)
    a.bat(0,-.037,.209,.073,plum)
    for j in range(10):a.oval(.118*sin(j*tau/10),-.044+.118*cos(j*tau/10),.207,.024,.024,ink,8)
    a.box(0,-.259,.172,.243,.049,.032,pale)
    for x in [-.147,.147]:a.box(x,.215,.151,.064,.087,.13,brass)
    a.ship("phone")
    a=Shop()
    a.soft(0,.056,0,.484,.109,.144,ink,.52)
    for s in [-1,1]:
        a.soft(s*.236,0,0,.145,.201,.174,ink,.59)
        a.oval(s*.236,-.034,.085,.057,.058,brass,14,.019)
        a.oval(s*.236,-.034,.09,.039,.039,dark,14)
    a.strand([(-.261-.081*sin(j*pi/96)+.018*cos(j*pi*.333),-.051-j*.008,.045+.019*sin(j*pi*.333)) for j in range(97)],.009,ink)
    a.strand([(-.24,-.819,.044),(-.159,-.84,.04),(-.147,-.781,.016),(-.147,-.52,-.097)],.012,ink)
    a.ship("handset")

    a=Shop()
    moss='79ad63'
    a.disc(0,.061,0,.501,.122,ink)
    a.disc(0,.121,0,.49,.036,brass)
    a.disc(0,.143,0,.451,.019,wood)
    a.soft(0,.991,0,.664,.654,.427,night,.55)
    a.soft(0,.967,.132,.355,.616,.26,'644070',.55)
    a.poly([(-.135,1.261),(0,1.037),(.125,1.261)],.274,ivory)
    a.dot(0,1.189,.292,.049,red)
    for k in range(3):a.dot(0,.851+.085*k,.272,.023,gold)
    a.disc(0,1.319,0,.169,.226,moss)
    a.soft(0,1.611,0,.674,.583,.539,moss,.471)
    a.soft(0,1.868,-.019,.708,.223,.559,coal,.392)
    for k in range(8):
        x=(k-3.5)*.076
        a.poly([(x-.061,1.837),(x+.046,1.846),(x+.003,1.72+.044*sin(k*2))],.268,coal)
    for s in [-1,1]:
        a.soft(.157*s,.524,0,.218,.59,.23,'37254a',.54)
        a.soft(.161*s,.251,.041,.276,.238,.422,ink,.46)
        a.box(.161*s,.174,.041,.274,.045,.408,coal)
        a.soft(.356*s,1.128,.016,.209,.29,.291,night,.66)
        a.tube((.352*s,1.141,.036),(.415*s,1.08,.397),.107,plum,10)
        a.soft(.416*s,1.083,.405,.185,.204,.172,moss,.51)
        for k in range(3):a.soft((.36+.057*k)*s,1.087,.493,.056,.131,.062,sage,.66,8,4)
        a.oval(.137*s,1.604,.271,.087,.083,ink,16,.021)
        a.oval(.137*s,1.607,.277,.063,.059,flame,14)
        a.oval(.124*s,1.601,.281,.032,.042,coal,12)
        a.dot(.121*s,1.621,.285,.009,ivory)
        a.tube((s*.058,1.674,.286),(s*.203,1.712,.263),.016,night)
        a.tube((s*.262,1.422,0),(s*.412,1.422,0),.037,'9ca8bc')
        a.tube((s*.381,1.422,0),(s*.411,1.422,0),.066,'bcc9c9')
        a.poly([(0,1.187),(.116*s,1.245),(.12*s,1.131)],.281,wine)
    a.strand([(-.142,1.47,.27),(0,1.439,.276),(.146,1.475,.269)],.011,ink)
    for x in [-.104,-.061,.059,.106]:a.tube((x,1.427,.278),(x+.01,1.475,.278),.006,ink)
    a.oval(0,.246,.373,.081,.081,gold,16,.14)
    a.oval(0,.246,.393,.062,.062,red,16,.024)
    a.ship("frank")

def room():
    a=Shop()
    for w,h,name in [(1.433,.85,'dresser'),(.678,.62,'nightstand')]:
        a=Shop()
        d=.728 if h>.7 else .656
        a.box(0,h*.498,0,w-.057,h-.131,d-.024,dark)
        for y,c in [(.075,brass),(.121,wood),(h-.05,brass),(h-.021,walnut)]:a.box(0,y,0,w,.042,d,c)
        for x in [-1,1]:
            a.leg(x*(w/2-.078),.272,.131,.055)
            a.box(x*(w/2-.064),h*.5,d*.5,.044,h-.124,.056,brass)
        n=3 if w>1 else 2
        for j in range(n):
            for k in range(n-1):
                width=(w-.17)/(n-1)
                ht=(h-.225)/n
                a.drawer((k-(n-2)*.5)*width,.145+(j+.5)*ht,d*.5,width-.014,ht-.014)
        if w>1:
            for j in range(5):a.book(.128+j*.074,h,-.184,.069,rnd(.182,.32),.179,pick([teal,ink,red,purple]))
            a.pumpkin(-.459,h,-.12,.145)
            for j in range(4):
                x,y,z=[(.393,h+.054,.143),(.501,h+.054,.148),(.447,h+.159,.14),(.28,h+.054,.169)][j]
                a.soft(x,y,z,.103,.103,.103,[teal,rose,pump,lilac][j],.24,8,6)
                a.star(x,y,z+.056,.035,flame)
        else:
            a.lathe(0,0,[(h,.091,ink),(.644,.131,brass),(.739,.086,ink),(.783,.111,gold),(.815,.111,purple),(1.113,.065,rose),(1.148,.065,ink),(1.185,.049,gold)],18)
            for j in range(7):
                t=j*2.4
                a.soft(.078*sin(t),.835+.039*j,.079*cos(t),.069,.094,.064,'ff8cb9',1,9,5)
            a.taper(-.207,h,.143,.134)
            a.taper(-.131,h,.169,.106)
        a.ship(name)
    a=Shop()
    for z in [-.186,.186]:
        for j in range(3):a.box(0,.069+.108*j,z,.559,.091,.041,walnut)
        for x in [-.223,.223]:a.box(x,.196,z,.043,.383,.052,brass)
    for s in [-1,1]:a.box(.252*s,.167,0,.039,.334,.41,wood)
    for k in range(7):
        z=.14-k*.043
        a.box(0,.24+.012*k,z,.421,.418,.038,pick([plum,red,teal,rose,ink]))
        a.oval(0,.294+.012*k,z+.02,.147,.147,ink)
        a.star(0,.29+.012*k,z+.025,.063,gold)
    a.ship('records')
    a=Shop()
    a.soft(0,.511,0,.267,1.01,.061,plum,.54)
    a.oval(0,.512,.034,.115,.214,rose,16)
    a.bat(0,.511,.043,.127)
    for y in [.183,.839]:
        a.box(0,y,.047,.11,.14,.066,brass)
        a.tube((-.162,y,.089),(.162,y,.089),.018,walnut)
        for s in [-1,1]:
            a.tube((s*.108,y,.089),(s*.17,y,.089),.061,mint,12)
            a.dot(.171*s,y,.089,.021,brass)
    a.ship("skateboard")
    a=Shop()
    a.soft(0,1.24,-1.051,1.719,1.017,.136,wine,.56)
    for s in [-1,1]:
        a.box(s*.819,1.19,-1.037,.113,1.065,.161,dark)
        a.pumpkin(s*.819,1.72,-1.027,.103)
    a.bat(0,1.52,-.953,.427)
    for j in range(11):a.dot((j-5)*.126,1.631+.084*cos(j*.628-3.14),-.981,.019,gold)
    a.box(0,.481,1.073,1.721,.166,.036,wood)
    a.box(0,.427,1.096,1.722,.021,.025,brass)
    for j in range(19):
        x=(j-9)*.091
        a.box(x,.855,.785,.093,.056,.49,plum if j%2 else wine)
        a.box(x,.774,1.036,.093,.193,.054,plum if j%2 else wine)
        a.box(x,.681,1.051,.024,.094,.024,gold)
    for j in [-.9,.9]:a.box(0,.885,.791+j*.201,1.731,.006,.021,brass)
    a.soft(.194,.924,.679,.256,.079,.166,ink,.56)
    for y in [.626,.671]:
        for x in [.128,.249]:a.dot(x,.966,y,.015,rose if x>.2 else mint)
    a.ship("bed")
    a=Shop()
    a.disc(0,.043,0,.403,.079,wood)
    for x,h in [(-.164,1.361),(.199,.915)]:
        a.disc(x,h/2,0,.073,h,brass,12)
        for j in range(1,int(h/.055)):a.disc(x,.055*j,0,.076,.019,pale,12)
        a.soft(x,h,0,.492,.106,.501,plum,.56)
        a.ring(x,h+.051,0,.23,.225,.024,rose,.9)
    a.soft(-.089,.584,0,.591,.542,.506,plum,.4)
    a.oval(-.091,.576,.254,.18,.171,ink,18)
    for s in [-1,1]:
        a.poly([(-.093+s*.126,.681),(-.093+s*.257,.718),(-.093+s*.21,.877)],.198,plum,.119)
    a.strand([(-.349,1.36,.116),(-.377,.993,.133)],.008,gold)
    a.dot(-.377,.959,.133,.061,rose)
    a.ship("tree")
    a=Shop()
    a.soft(0,.209,0,.579,.374,.449,ivory,.89)
    a.soft(.184,.397,0,.174,.484,.19,ivory,.84)
    a.soft(.236,.615,0,.264,.232,.235,ivory,.84)
    a.soft(.401,.584,0,.188,.078,.177,pump,.53)
    for s in [-1,1]:
        a.dot(.277,.644,.103*s,.024,ink)
        a.soft(-.063,.231,.176*s,.379,.19,.139,pale,.67)
        a.soft(.111,.058,.145*s,.22,.087,.126,pump,.62)
    a.disc(.19,.476,0,.122,.078,wine)
    a.bat(.194,.48,.125,.093)
    a.ship('goose')


def details():
    a=Shop()
    a.pumpkin(0,0,0,.489)
    a.ship('jack')
    a=Shop()
    for y,w,c in [(.063,.742,wood),(.118,.641,brass),(.494,.431,wood),(.871,.416,dark),(.931,.593,brass),(.989,.71,wood)]:
        a.disc(0,y,0,w*.5,.092,c,10)
    a.lathe(0,0,[(.139,.285,wood),(.234,.19,brass),(.761,.149,wood),(.901,.266,walnut)],12)
    a.pumpkin(0,1.024,0,.416)
    a.ship("plinth")
    a=Shop()
    for i in range(12):
        t=i*tau/12
        a.tube((0,0,0),(.948*cos(t),.948*sin(t),0),.005,'c4b6ce',4)
        for j in range(1,6):
            w=j*.167
            a.strand([(w*cos(t),w*sin(t),0),(.882*w*cos(t+pi/12),.882*w*sin(t+pi/12),.018),(w*cos(t+pi/6),w*sin(t+pi/6),0)],.004,'a883a1')
    a.ship('lace')
    a=Shop()
    for x in [-.62,.62]:
        for y in [.023,.119,1.7,1.82]:
            a.box(x,y,0,.21,.072,.296,brass if y in [.023,1.82] else walnut)
        a.box(x,.903,0,.153,1.794,.235,wood)
    for y in [.107,.593,1.132,1.702]:
        a.box(0,y,0,1.38,.082,.432,wood)
        a.box(0,y+.028,.21,1.414,.023,.027,gold)
    for j in range(9):
        a.book(-.475+j*.081,.15,0,.077,rnd(.321,.398),.298,pick([teal,plum,wine,ink,brass]))
    a.pumpkin(.347,.645,0,.205)
    a.pumpkin(-.221,1.182,0,.21)
    for j in range(4):
        a.taper(-.495+j*.137,.634,.053,rnd(.239,.362))
        a.book(.14+j*.096,1.178,0,.09,rnd(.311,.479),.268,pick([teal,wine,plum]))
    a.bat(0,1.993,0,.54)
    for x in [-.48,.48]:a.taper(x,1.754,.076,.275)
    a.ship('hutch')


if __name__=='__main__':
    walls("east",13.4,[(-2.8,.179)])
    walls("west",13.4,[(-3.6,.179),(2.5,.179)])
    walls("north",14.4,[])
    walls("south",14.4,[ (0,.85) ])
    pumpkin_lights()
    cabinet()
    bags()
    burrows()
    autumn()
    curiosity()
    room()
    details()
