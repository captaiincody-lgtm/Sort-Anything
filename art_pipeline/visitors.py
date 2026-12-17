"""Halloween visitors. Build with Blender 3.6 --background --factory-startup -P art_pipeline/visitors.py.
Object origins are the pivots for the procedural puppet, +Z towards the player, Y up.
"""
from math import sin, cos, pi, tau, sqrt
from pathlib import Path
import sys, bpy
sys.path.insert(0,str(Path(__file__).parent))
from hallows import Shop, ROOT, OUT, tint

ink='20162f'
coal='130f22'
wine='782044'
purple='48255f'
violet='744599'
lilac='bd80eb'
gold='ffb43e'
pale='ffe3a3'
orange='f56526'
white='fff9e9'
rose='ef5668'
red='c42d4c'
hair='562433'
chestnut='8b3840'
copper='cf6040'
skin='ffbf94'
peach='ff9b73'
teal='27c9bf'
mint='aaffec'
blue='314772'
m=Shop()
mat=bpy.data.materials.new("Velvet")
mat.use_nodes=True
mat.use_backface_culling=False
tree=mat.node_tree
node=tree.nodes.new('ShaderNodeVertexColor')
node.layer_name='Paint'
tree.links.new(node.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])

# Vertex alpha carries a palette tag, so no duplicated rigs or material variants are needed.
tags={}
def palette(tag,*colors):
    for c in colors:
        tags[c]=tag
        for j in range(10):
            tags[tint(c,.75+.025*j)]=tag
palette(.84,hair,chestnut,copper)
palette(.67,skin,peach)
palette(.5,teal,'126574')
palette(.33,violet,purple)

def part(name):
    global m
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(m.verts,[],m.faces)
    mesh.update()
    assert not mesh.validate(),name
    col=mesh.color_attributes.new(name='Paint',type='BYTE_COLOR',domain='CORNER')
    for f,c in zip(mesh.polygons,m.colors):
        rgba=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(tags.get(c,1.),)
        for i in f.loop_indices: col.data[i].color=rgba
    mesh.materials.append(mat)
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    m=Shop()

def oval(x,y,z,r,h,c):
    m.oval(x,y,z,r,h,c,24,.003)

def ball(x,y,z,w,h,d,c):
    m.soft(x,y,z,w,h,d,c,.88,16,10)

def line(coords,width,c):
    m.strand(coords,width,c)

def curl(points,c,lit=None):
    # Tapered rings following a swept lock, with a thin painted highlight.
    for j,(a,b) in enumerate(zip(points,points[1:])):
        def pt(p,t):
            x,y,z,r=p
            return (x+r*cos(t),y,z+r*.67*sin(t))
        for k in range(12):
            u=k*tau/12
            v=(k+1)*tau/12
            m.face([pt(a,u),pt(b,u),pt(b,v),pt(a,v)],lit if lit and k==4 and j==1 else tint(c,1-.12*cos(u)))

def bow(x,y,z,r,c):
    for s in [-1,1]:
        m.poly([(x,y),(x+s*r,y+.61*r),(x+s*r*.89,y-.52*r)],z,c,.022)
        line([(x,y,z+.002),(x+s*r*.64,y+r*.13,z+.002)],.004,tint(c,.67))
    ball(x,y,z+.004,r*.59,r*.62,r*.45,gold)

def face():
    m.soft(0,0,0,.613,.599,.55,skin,.81,36,24)
    for s in [-1,1]:
        ball(.289*s,-.046,.015,.108,.14,.093,skin)
        ball(.304*s,-.049,.052,.06,.079,.031,peach)
        ball(.301*s,-.115,.053,.032,.046,.03,gold)
        # Rosy cheeks and freckles painted along the curve of the face.
        def surface(x,y):
            return .275*max(.001,1-(abs(x)/.3065)**(2/.81)-(abs(y)/.2995)**(2/.81))**(.81/2)
        for k in range(24):
            pts=[(.189,-.117)]+[(.189+.054*cos(t*tau/24),-.117+.026*sin(t*tau/24)) for t in [k,k+1]]
            m.face([(s*x,y,surface(x,y)+.004) for x,y in pts],'ff8474')
        for x,y in [(.159,-.111),(.185,-.102),(.201,-.122)]:
            oval(s*x,y,surface(x,y)+.009,.006,.005,'b34c46')
    ball(0,-.087,.264,.046,.033,.039,peach)
    oval(-.006,-.082,.284,.009,.004,pale)
    part("Face")
    # Independent whites, pupils, eyelids and eyebrows for gaze and asymmetrical blinks.
    oval(0,.005,0,.077,.092,ink)
    oval(0,-.002,.004,.071,.083,white)
    part("Lash")
    oval(0,0,0,.055,.076,'27152b')
    oval(0,-.004,.002,.048,.063,'126574')
    oval(0,-.019,.004,.044,.048,teal)
    oval(0,.011,.006,.039,.055,'151326')
    oval(-.019,.036,.009,.017,.019,'ffffff')
    m.star(.019,-.026,.011,.015,white)
    oval(-.015,-.052,.01,.01,.005,mint)
    part("Iris")
    line([(i*.014,.025-.0016*i*i,.0) for i in range(-5,6)],.009,ink)
    part("Blink")
    line([(i*.012,.009-.0012*i*i,.0) for i in range(-4,5)],.009,hair)
    part("Brow")
    line([(i*.011,.00125*i*i-.009,0) for i in range(-5,6)],.006,wine)
    part("Smile")
    oval(0,0,0,.026,.028,wine)
    oval(0,-.012,.004,.016,.01,rose)
    part("Gasp")
    m.poly([(-.078,.022),(-.048,.017),(.052,.017),(.078,.022),(.066,-.017),(.045,-.043),(0,-.054),(-.042,-.045),(-.066,-.017)],0,'5a1833',.005)
    m.poly([(-.061,.016),(.061,.016),(.049,-.004),(-.046,-.004)],.003,white)
    oval(-.002,-.033,.005,.042,.014,'ff7d85')
    part("Grin")
    ball(0,.056,-.065,.695,.665,.599,hair)
    for s in [-1,1]:
        for j in range(3):
            x=.27+j*.02
            z=.154-j*.09
            curl([(s*.216,.221,z-.04,.074),(s*x,.105,z,.082),(s*(x+.004),-.056,z+.024,.057),(s*(x+.022),-.191,z,.025),(s*(x+.072),-.198,z,.001)],chestnut if j==0 else hair,copper)
    for x,y,dx,r in [(-.167,.101,-.076,.099),(.209,.066,.057,.094),(.108,.129,.076,.089),(-.062,.097,-.092,.124),(.018,.128,-.066,.092)]:
        z=.288-.95*x*x
        curl([(x,.294,z-.124,r*.51),(x,.239,z-.041,r),(x+dx*.37,.175,z,r*.78),(x+dx,y,z+.011,.001)],chestnut,copper)
    for i in range(2):
        line([(-.269,.119-i*.042,.212),(-.217,.15-i*.042,.256)],.008,gold)
    part("Locks")
    for i in range(3):
        ball(.008*(-1)**i,-.063*i,0,.132-i*.016,.133,.127-i*.013,chestnut)
        line([(-.03,-.063*i+.01,.056),(.019,-.063*i-.025,.061)],.005,copper)
    ball(0,-.243,0,.084,.13,.093,hair)
    bow(0,-.193,.043,.08,orange)
    part("Braid")

def body():
    m.lathe(0,0,[(0,.13,ink),(.019,.215,ink),(.047,.219,gold),(.229,.172,purple),(.407,.214,violet),(.463,.175,purple),(.475,.088,violet)],24)
    m.disc(0,.017,0,.204,.027,ink)
    for j in range(3):
        ball(0,.145+.082*j,.19,.032,.032,.025,gold)
    m.ring(0,.416,0,.198,.194,.043,orange,1)
    m.ring(0,.455,0,.189,.181,.033,gold,1)
    bow(0,.397,.22,.117,red)
    m.star(0,.396,.249,.026,pale)
    part("Coat")
    for i in range(18):
        a=.75+4.78*i/18
        b=.75+4.78*(i+1)/18
        def pt(t,y,r):
            return (sin(t)*r,y,cos(t)*r)
        c=purple if i%2 else '562667'
        m.face([pt(a,.438,.196),pt(b,.438,.196),pt(b,.023,.309),pt(a,.023,.309)],c)
        m.face([pt(a,.023,.309),pt(b,.023,.309),pt((a+b)/2,-.041,.33)],ink)
        m.tube(pt(a,.032,.311),pt(b,.032,.311),.009,gold)
    part("Cape")
    m.tube((0,0,0),(0,-.318,0),.068,ink,12)
    for i in range(4):m.disc(0,-.124-i*.044,0,.07,.022,orange,12)
    m.soft(0,-.33,.039,.177,.129,.247,purple,.56)
    m.soft(0,-.381,.039,.181,.055,.254,ink,.51)
    m.box(0,-.298,.132,.081,.041,.018,gold)
    part("Boot")
    ball(0,0,0,.169,.159,.155,violet)
    m.tube((0,0,0),(0,.238,0),.067,violet,12)
    part("Sleeve")
    ball(0,0,0,.13,.13,.13,purple)
    m.tube((0,0,0),(0,.225,0),.063,purple,12)
    for i in range(2):m.disc(0,.16+i*.041,0,.068,.024,orange,16)
    m.disc(0,.225,0,.073,.028,gold,16)
    part("Cuff")
    ball(0,0,0,.137,.124,.084,skin)
    for i,h in enumerate([.069,.088,.081,.059]):
        x=(i-1.5)*.034
        ball(x*1.19,.039+h*.44,0,.038,h+.025,.05,skin)
    ball(-.066,.014,.017,.059,.08,.06,skin)
    part("Hand")
    m.soft(0,0,0,.153,.138,.102,skin,.69)
    for i in range(4):ball((i-1.5)*.033,.015,.035,.036,.09,.05,skin)
    ball(-.049,.048,.041,.061,.054,.05,peach)
    part("Fist")

def hats():
    # The catalog order also drives the costume selection in WindowVisitor.gd.
    for i in range(18):
        if i in (1,2):
            c=purple if i==1 else blue
            m.lathe(0,0,[(.209,.01,ink),(.222,.477,ink),(.248,.477,c),(.26,.46,gold),(.273,.287,c),(.295,.282,orange),(.35,.255,orange),(.371,.242,gold)],32)
            curl([(0,.361,0,.253),(-.024,.492,.018,.174),(.028,.626,.016,.094),(.152,.663,.012,.041),(.224,.589,.019,.002)],c,lilac)
            m.bat(0,.32,.29,.123)
            for x,y in [(-.128,.433),(.064,.477),(.01,.571)]:
                m.star(x,y,.181-(y-.43)*.65,.034,pale)
            if i==1:
                for s in [-1,1]:
                    m.poly([(s*.16,.226),(s*.319,.402),(s*.338,.231)],.169,coal,.108)
                    m.poly([(s*.228,.249),(s*.309,.364),(s*.316,.246)],.177,rose)
            else:
                for x in [-.318,.318]:m.star(x,.254,.366,.041,teal)
        elif i==3:
            m.pumpkin(0,.184,-.011,.291)
            m.ring(0,.21,0,.339,.335,.03,orange,1)
        elif i in (0,13):
            for s in [-1,1]:
                m.poly([(s*.176,-.271),(s*.451,.062),(s*.343,-.36)],.036,wine,.052)
                m.poly([(s*.217,-.258),(s*.42,.018),(s*.338,-.286)],.044,red)
            m.disc(0,.254,0,.318,.036,ink)
            m.lathe(0,0,[(.261,.214,ink),(.34,.201,red),(.516,.235,ink),(.529,.001,ink)])
            m.bat(0,.329,.242,.157,red if i==13 else violet)
            if i==13:
                for x in [-.055,.055]:m.poly([(x-.016,-.132),(x+.016,-.132),(x,-.167)],.273,white)
        elif i in (4,6,16,17):
            c=[white,ink,ink,purple][[4,6,16,17].index(i)]
            ball(0,.204,-.056,.727,.511,.695,c)
            m.ring(0,.215,0,.345,.315,.04,c,1)
            if i==4:
                for s in [-1,1]:
                    ball(s*.339,-.015,.03,.12,.573,.446,white)
                    oval(s*.079,.342,.278,.027,.037,ink)
                oval(0,.298,.302,.021,.023,ink)
            elif i==17:
                for s in [-1,1]:
                    line([(s*.11,.4,0),(s*.178,.567,0),(s*.269,.619,0)],.021,ink)
                    ball(s*.269,.619,0,.077,.08,.08,rose)
                    ball(s*.152,.335,.204,.13,.13,.1,red)
                    oval(s*.144,.344,.253,.033,.034,rose)
            else:
                oval(0,.326,.25,.105,.077,white)
                m.box(0,.269,.272,.116,.067,.028,white)
                for s in [-1,1]:oval(s*.044,.329,.26,.029,.029,ink)
                if i==16:
                    for j in range(6):ball(0,.455,.122-j*.069,.105,.261-abs(j-2)*.037,.135,rose)
        elif i==7:
            m.ring(0,.198,0,.305,.287,.022,ink,1)
            for s in [-1,1]:
                m.poly([(s*.108,.238),(s*.315,.539),(s*.327,.12 )],.191,ink,.162)
                m.poly([(s*.172,.246),(s*.291,.469),(s*.296,.194)],.196,rose)
                for k in range(2):line([(s*.177,-.103-k*.026,.24),(s*.299,-.086-k*.054,.176)],.006,ink)
            bow(.242,.234,.294,.108,red)
        elif i==8:
            for j in range(9):
                x=(j-4)*.076
                curl([(x*.7,.218,.035,.094),(x,.374-abs(x)*.4,.042,.076),(x*1.46,.524-abs(x)*.44,.023,.001)],white)
            for s in [-1,1]:
                oval(s*.126,.265,.324,.116,.091,ink)
                oval(s*.126,.265,.328,.093,.076,teal)
                line([(s*.126-.033,.252,.334),(s*.126+.007,.306,.334)],.012,white)
        elif i in (5,9,12,14):
            c=[violet,teal,gold,ink][[5,9,12,14].index(i)]
            m.ring(0,.218,0,.315,.282,.029,c,1)
            for j in range(9):
                x=(j-4)*.07
                y=.273+(.135 if j==4 else .053 if j%2==0 else 0)
                z=.314-x*x*1.83
                m.poly([(x-.049,.213),(x,y),(x+.049,.213)],z,c,.031)
                m.dot(x,y,z,.019,pale)
            m.star(0,.273,.329,.049,rose)
            if i==9:
                for s in [-1,1]:
                    oval(s*.338,-.226,-.256,.187,.32,teal)
                    oval(s*.354,-.23,-.244,.144,.256,mint)
            if i==14:
                ball(.216,.269,.254,.108,.108,.102,ink)
                for s in [-1,1]:
                    for j in range(3):line([(.216,.269,.25),(.216+s*.079,.321-j*.035,.25),(.216+s*.1,.294-j*.035,.25)],.007,ink)
                    m.dot(.216+s*.019,.27,.303,.01,red)
            if i==5:
                ball(0,.259,0,.672,.31,.559,purple)
                for j in range(7):m.dot((j-3)*.082,.19,.311-(j-3)**2*.012,.023,gold)
        elif i==10:
            m.ring(0,.224,0,.314,.287,.051,white,1)
            for s in [-1,1]:
                ball(s*.346,.013,.011,.138,.28,.235,white)
                ball(s*.388,.013,.024,.119,.172,.16,blue)
            ball(0,.249,0,.659,.297,.603,white)
            m.star(0,.3,.289,.066,blue)
        elif i==11:
            m.lathe(0,0,[(.25,.195,rose),(.32,.156,rose),(.4,.117,pale),(.471,.084,rose),(.62,.002,pale)])
            ball(0,.616,0,.137,.13,.13,red)
            ball(0,-.087,.287,.084,.084,.074,red)
            for j in range(9):m.dot((j-4)*.048,.249,.19-abs(j-4)*.017,.041,teal)
        elif i==15:
            m.poly([(-.412,.402),(-.215,.335),(0,.492),(.215,.335),(.412,.402),(.302,.211),(-.302,.211)],.282,ink,.325)
            line([(-.323,.215,.286),(.323,.215,.286)],.014,gold)
            oval(0,.352,.291,.071,.064,white)
            for s in [-1,1]:
                oval(s*.028,.35,.296,.017,.023,ink)
                line([(s*.102,.282,.296),(-s*.102,.311,.296)],.009,white)
        part("Costume%02d"%i)
    line([(0,0,0),(0,-.086,0)],.005,gold)
    m.star(0,-.118,0,.054,gold)
    m.star(0,-.118,.005,.028,white)
    part("Charm")

face()
body()
hats()
bpy.ops.export_scene.gltf(filepath=str(OUT/'visitor.glb'),export_colors=True,export_animations=False)
print("Visitor parts",len(bpy.context.scene.objects))
