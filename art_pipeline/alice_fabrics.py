"""Original pixel fabrics, flooring and skyline for Alice's bedroom. Run via alice_room.py."""
import numpy as np
from pathlib import Path
import zlib, struct
from math import pi, sin, cos, tau
from random import Random

OUT=Path(__file__).resolve().parents[1]/'assets/textures/alice_room'
OUT.mkdir(exist_ok=True)
rng=Random(1987)
noise=np.random.default_rng(731)


def rgb(c):
    return np.array(list(bytes.fromhex(c)),dtype=float)


def write(name,buf):
    def chunk(k,b):
        return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b))
    h,w=buf.shape[:2]
    rows=np.clip(buf,0,255).astype('uint8')
    data=b''.join(b'\0'+line.tobytes() for line in rows)
    (OUT/(name+'.png')).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))
                                   +chunk(b'IDAT',zlib.compress(data,9))+chunk(b'IEND',b''))


class Canvas:
    def __init__(self,w,h,c):
        self.y,self.x=np.indices((h,w))
        self.im=np.zeros((h,w,3))+rgb(c)

    def mask(self,m,c):
        self.im[m]=rgb(c)

    def oval(self,x,y,r,h,c):
        self.mask(((self.x-x)/r)**2+((self.y-y)/h)**2<=1,c)

    def box(self,x,y,w,h,c):
        self.im[max(0,y):y+h,max(0,x):x+w]=rgb(c)

    def poly(self,p,c):
        m=np.zeros_like(self.x,dtype=bool)
        for (x,y),(u,v) in zip(p,p[1:]+p[:1]):
            if v!=y:
                m^=((self.y<y)!=(self.y<v))&(self.x<x+(self.y-y)*(u-x)/(v-y))
        self.mask(m,c)

    def star(self,x,y,r,c):
        self.mask(np.sqrt(abs(self.x-x)/r)+np.sqrt(abs(self.y-y)/r)<=1,c)


def night():
    a=Canvas(216,288,'1b163f')
    x,y=a.x,a.y
    r=np.hypot(x-101,y-79)
    f=(np.minimum(y/192,1)*14).astype(int)/14
    a.im+=(f[:,:,None]*[108,69,106]+np.exp(-r[:,:,None]/38)*[60,100,162])
    for i in range(164):
        u,v=rng.randrange(215),rng.randrange(185)
        if i%13==0:a.star(u,v,rng.randrange(2,5),'fff3cf')
        else:a.im[v,u]=rgb(rng.choice(['6ab4f7','badbff','eee0fd']))
    a.oval(101,79,31,31,'c0eaff')
    a.oval(102,78,29,29,'fff3d7')
    for u,v,rx in [(89,69,7),(85,81,5),(112,96,5),(94,65,3),(118,78,2),(91,87,2)]:
        a.oval(u,v,rx,rx*.78,'d7e6e3')
    for u,v in [(0,62),(126,99),(65,117),(9,144),(151,73),(27,95)]:
        for j in range(8):
            a.oval(u+rng.randrange(52),v+rng.randrange(-4,5),rng.randrange(12,41),rng.randrange(1,4),'9ab3df' if v<110 else 'b28cd0')
    for k,c in enumerate(['544e93','423774','292a59']):
        a.mask(y>155+k*18+np.sin(x/21+k*5)*8+np.cos(x/8)*3,c)
    write('midnight',a.im)
    a.im[:]=0
    for k in range(2):
        for u in range(-8,216,13+4*k):
            h=rng.randrange(13,58)
            v=226+32*k-h
            c=['302553','1c1838'][k]
            a.box(u,v,16+k*4,h+64,c)
            a.poly([(u-1,v),(u+8,v-13),(u+18,v)],c)
            a.box(u+3,v-13,3,12,c)
            for i in range(3):
                for j in range(3):
                    if rng.random()<.42:
                        a.box(u+3+i*4,v+6+j*10,2,4,rng.choice(['f7a373','ffdb90','c69edc']))
    for u,v,r in [(59,172,10),(151,155,12),(168,185,6)]:
        a.box(u-r,v,2*r,83,'20183e')
        a.poly([(u-r-2,v),(u,v-r*4),(u+r+2,v)],'211943')
        a.box(u-1,v-r*4-8,2,18,'211943')
        for i in [-1,1]:a.box(u+4*i-1,v+6,3,10,'ffac69')
    write('roofs',a.im)
    a.im[:]=0
    for u,v in [(25,107),(194,124),(184,155),(40,171),(134,196),(73,210)]:
        a.box(u-2,v+22,4,157,'10112a')
        for i in range(9):
            w=int(5+i*2.7)
            a.poly([(u,v+i*11),(u-w,v+i*11+34),(u,v+i*11+29),(u+w,v+i*11+34)],'10112a')
    write('pines',a.im)


def carpet():
    a=Canvas(384,320,'24152f')
    x,y=a.x-192,a.y-160
    u,v=abs(x),abs(y)
    gold,red,rose,pale,base='f1ad80','96244e','e2557e','ffe3c1','21142e'
    a.mask(((x//24+y//24)%2)==1,'341b3b')
    border=np.minimum(192-u,160-v)
    for w,c in [(24,red),(21,rose),(18,base),(7,rose),(5,red),(3,base)]:
        a.mask(border<w,c)
    a.mask((border<18)&(border>=7)&((np.where(192-u<160-v,y,x)//11)%2==0),rose)
    for i in [-1,1]:
        for j in [-1,1]:
            for k in range(3):
                a.star(192+i*(148-k*21),160+j*(116-k*5),[12,5,3][k],gold)
                if k:a.star(192+i*148,160+j*(116-k*20),4,gold)
    rr=np.hypot(x,y)
    for r,c in [(124,rose),(121,red),(116,base),(108,'bc376b'),(105,'461f45')]:
        a.mask(rr<=r,c)
    for i in range(36):
        t=i*tau/36
        a.oval(192+round(112*cos(t)),160+round(112*sin(t)),2,2,gold)
    for sign in [-1,1]:
        for f,c in [(1,rose),(.9,base)]:
            a.poly([(192+sign*(60+(px-60)*f),160+py*f) for px,py in [(46,-4),(103,-49),(162,-47),(146,-22),(149,12),(122,6),(105,38),(87,25),(64,44)]],c)
    a.oval(192,156,84,84,gold)
    a.oval(198,144,76,76,'461f45')
    a.mask((v<18+np.sqrt(np.maximum(0,58**2-u**2))*.59)&(u<59),base)
    for s in [-1,1]:
        a.poly([(192+s*56,162),(192+s*51,91),(192+s*11,128)],base)
        a.poly([(192+s*45,133),(192+s*44,108),(192+s*24,127)],rose)
        a.oval(192+s*25,159,12,13,pale)
        a.oval(192+s*26,158,5,11,base)
        a.star(192+s*20,152,4,'ffffff')
        for j in range(2):
            a.oval(192+s*(33+j*5),177,1.5,3,rose)
        a.star(192+s*72,110,10,pale)
        a.poly([(192,218),(192+s*34,202),(192+s*33,237)],red)
        a.poly([(192,218),(192+s*28,210),(192+s*27,229)],rose)
    a.oval(192,218,11,11,gold)
    a.oval(192,218,7,7,base)
    a.poly([(186,171),(198,171),(192,177)],rose)
    a.star(192,133,10,gold)
    write('familiar',a.im*(1+noise.normal(0,.035,x.shape)[:,:,None]))


def surfaces():
    y,x=np.indices((512,512))
    planks=(y//28)
    phase=(x+planks*99)%188
    grain=np.sin(y*2.55+np.sin(x*.081+y*.1)+np.sin(x*.028)*2)
    l=1+grain*.045+noise.normal(0,.031,x.shape)+np.cos(planks*2+np.floor((x+planks*99)/188)*4)*.073
    l[(y%28==0)|(phase<1)]*=.48
    l[y%28==1]*=1.22
    l*=(1-.38*(np.maximum(abs(x-256),abs(y-256))/256)**8)
    write('walnut',l[:,:,None]*rgb('9a584d'))
    a=Canvas(96,112,'492c50')
    for i,j in [(0,0),(0,112),(48,56),(96,0),(96,112)]:
        r,t=abs(a.x-i),abs(a.y-j)
        a.mask(abs(r+(.857*t)-48)<1.3,'583559')
        a.mask(abs(r+(.857*t)-41)<.78,'60365a')
        a.mask((r<13)&(t<25)&(r<13-.48*t),'5a3358')
        a.mask((r<6-.34*t),'724164')
        a.mask(((r-14)/5)**2+((t-7)/9)**2<1,'613a5e')
        a.mask((r<1.5)&(t<32),'6e4266')
    write('damask',a.im*(1+noise.normal(0,.027,a.x.shape)[:,:,None]))


def records():
    for i,(title,c,ink) in enumerate([('punk_sk8r','ff3581','290f2f'),('metal_crypt','f82747','210e22'),
                                     ('emo_anthem','b77bff','150d25'),('kawaii_pop','ff96ab','922242'),
                                     ('dreamy_girl','8dcff4','362650'),('puzzle','ea5887','2b183c')]):
        a=Canvas(192,192,ink)
        x,y=a.x,a.y
        a.mask((x<7)|(x>185)|(y<7)|(y>185),c)
        a.mask((x<4)|(x>188)|(y<4)|(y>188),ink)
        pale='fff0ce'
        if i==0:
            a.mask(((x+y)//19%4==1)|((x-y)//19%4==1),c)
            a.mask(((x+y)%76<3)|((x-y)%76<3),pale)
            a.oval(96,95,72,72,ink)
            for k,h in [(1,c),(.72,pale)]:
                a.poly([(96+k*u,95+k*v) for u,v in [(-27,14),(8,-72),(46,-72),(13,-15),(41,-15),(-25,70),(-1,14)]],h)
        elif i==1:
            a.oval(96,88,66,66,c)
            a.oval(103,84,60,62,ink)
            for u,h in [(42,91),(96,51),(150,91)]:
                a.box(u-14,h,28,179-h,c)
                a.poly([(u-21,h),(u,h-44),(u+21,h)],c)
                a.box(u-5,h+7,10,24,pale)
            a.oval(96,160,19,30,ink)
            a.box(71,162,50,20,ink)
            a.star(94,107,17,pale)
        elif i==2:
            for n in range(24):
                t=n*tau/24
                a.poly([(96+61*cos(t),85+42*sin(t)),(96+85*cos(t+.124),85+66*sin(t+.124)),(96+61*cos(t+.24),85+42*sin(t+.24))],c)
            a.mask(((x-96)/63)**2+abs((y-85)/34)<1,pale)
            for r,v in [(29,c),(17,ink),(9,c)]:a.oval(96,85,r,r,v)
            a.star(108,73,9,pale)
            a.poly([(96,121),(85,149),(96,161),(107,149)],c)
        elif i==3:
            a.mask(((x//16+y//16)%2==1),'c94c74')
            a.oval(96,96,75,75,pale)
            for s in [-1,1]:
                a.oval(96+s*18,93,30,28,c)
                a.poly([(96+s*46,97),(96,154),(96-s*16,103)],c)
                a.oval(96+s*23,66,26,15,ink)
            a.oval(96,65,10,10,c)
            for j in range(3):
                for h in range(3-j):a.oval(74+22*h+j*11,90+18*j,3,5,pale)
        else:
            a.mask((y<180)&(x>10)&(x<182)&(y>10), '573578' if i==4 else '8d2757')
            a.oval(99,89,77,77,'ffd69b')
            a.oval(117,76,69,71,c)
            for u,v in [(27,34),(35,136),(96,41),(163,42),(158,142),(132,26)]:a.star(u,v,12,pale)
            for s in [-1,1]:
                a.poly([(96+s*57,111),(96+s*52,44),(96+s*3,83)],ink)
                a.poly([(96+s*48,87),(96+s*46,59),(96+s*21,81)],c)
            a.oval(96,108,61,48,ink)
            for s in [-1,1]:
                a.oval(96+s*26,107,10,13,pale)
                a.oval(96+s*26,109,6,10,ink)
                a.oval(93+s*26,104,3,4,pale)
                a.oval(96+s*39,123,9,4,c)
                a.oval(96+s*17,155,17,11,'f23d6d')
                for j in range(3):a.box(96+s*58-12,115+j*6,24,2,pale)
            a.star(96,86,11,c)
            a.oval(96,120,5,3,c)
            a.oval(96,155,8,8,pale)
        if i<5:
            for u in range(16,53,4):a.box(u,167,rng.randrange(1,4),9,pale)
            a.box(138,167,38,3,pale)
            a.box(154,173,22,3,c)
        write('../props/puzzle_goth_kitty' if i==5 else '../vinyls/vinyl_'+title,a.im*(1+noise.normal(0,.039,a.x.shape)[:,:,None]))


night()
carpet()
surfaces()
records()
