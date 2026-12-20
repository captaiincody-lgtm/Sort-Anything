"""Run with Blender -b -P room_tones.py. Seeded stereo field synthesis at 32 kHz."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from after_hours import SR, TAU, render, song
import numpy as np

sin, exp, rng = np.sin, np.exp, np.random.default_rng(411)


def air(n, low, high):
    # Periodic colored noise. Filter in the frequency domain to avoid a loop transient.
    hz = np.fft.rfftfreq(n, 1/SR)
    band = (1 - exp(-(hz / low)**4))*exp(-(hz/high)**2)
    data = np.fft.irfft(np.fft.rfft(rng.normal(size=n))*band, n)
    return data/data.std()


def bed(name, low, high):
    seconds = 28
    n = seconds*SR
    t = np.arange(n)/SR
    width = np.array([air(n,low,high),air(n,low,high)]).T
    width *= (.42 + .08*sin(t*TAU*3/seconds) + .05*sin(t*TAU*7/seconds))[:,None]
    width += (.5*air(n,low,high*.76))[:,None]

    def event(at, freq, decay, amplitude, style='tap', pan=None):
        if pan is None: pan = rng.uniform(-.85,.85)
        x = np.arange(int(decay*SR*6))/SR
        phase = TAU*freq*x
        env = exp(-x/decay)*np.minimum(1,x*1700)
        if style == 'water':
            y = sin(phase*(1+.55*(1-exp(-x*42))))+.26*sin(2.6*phase)
        elif style == 'insect':
            y = (sin(phase)+.33*sin(phase*1.08))*np.maximum(0,sin(x*TAU*24))**2
        elif style == 'burst':
            y = rng.normal(size=len(x))*.5+sin(phase)*.3
        elif style == 'wind':
            y = air(len(x),freq,3*freq)*np.sin(np.pi*x/(6*decay))**2
            env = 1.
        else:
            y = sin(phase)+.37*sin(phase*2.52)+.15*sin(phase*3.71)
        idx = (round(SR*at)+np.arange(len(x))) % n
        width[idx] += (y*env*amplitude)[:,None]*np.sqrt([1-pan,1+pan])

    if name=='bedroom':
        # Soft rain on a pane of glass, occasional heavier beads on the sill.
        width += (.13*air(n,1800,5500))[:,None]
        for _ in range(680):
            event(rng.uniform(0,seconds),rng.uniform(440,2150),rng.uniform(.004,.029),
                  rng.uniform(.45,2.85),'burst')
        for i in range(38):
            event(rng.uniform(0,seconds),rng.uniform(300,640),.027,2.35,'water')
        for i in (2,11,20): event(i,95,1.19,.55,'wind')
    if name=='hallway':
        # Alternating pendulum and distant settling timber.
        for i in range(seconds*2):
            event(i*.5,794 if i%2 else 595,.016,4.8,'tap',-.35)
            event(i*.5+.008,1482,.012,2.8,'burst',-.35)
        for i in (3.1,13.8,22.3):
            event(i,165,.065,1.67)
            event(i+.147,144,.087,1.25)
        width += (.18*sin(TAU*120*t))[:,None]
    if name=='halloween':
        for j in range(24):
            pos = rng.uniform(0,seconds)
            pan = rng.uniform(-.9,.9)
            freq = rng.uniform(2880,3550)
            for k in range(rng.integers(1,4)):
                event(pos+k*.32,freq,.081,.78,'insect',pan)
        for i in [1,7,12,18,25]: event(i,670,.4,.38,'wind')
    if name=='potion_pantry':
        for j in range(60):
            pos = rng.uniform(0,seconds)
            pan = rng.uniform(-.65,.65)
            for k in range(rng.integers(1,5)):
                event(pos+.108*k,rng.uniform(135,612),.022,rng.uniform(1,4.6),'water',pan)
        for pos,freq in [(4.3,880),(9.8,1174),(17.3,659),(24.1,880)]:
            event(pos,freq,.28,.66)
            event(pos+.008,freq*1.003,.4,.38)
    if name=='parlour':
        for i in range(470):
            event(rng.uniform(0,seconds),rng.uniform(150,1450),rng.uniform(.002,.021),
                  rng.uniform(1.1,5.3),'burst')
        for j in range(9): event(j*3.07,334,.2,.46,'wind')
        for j in (6.4,18.6,24.3):
            event(j,1633,.1,.88,'tap',.47)
            event(j+.12,1966,.045,.76,'tap',.47)
    if name in ('aquarium','deep'):
        deep = name=='deep'
        for j in range(72):
            event(rng.uniform(0,seconds),rng.uniform(80,260) if deep else rng.uniform(280,1100),
                  rng.uniform(.016,.071),rng.uniform(.65,2.75),'water')
        for j in range(7): event(j*4,85 if deep else 510,.62,.54,'wind')
        if deep: width += (.24*sin(TAU*73*t+.8*sin(t*TAU/7)))[:,None]
    render('air_'+name,width,-23)


def effect(name,length,level,events,noise=None):
    t = np.arange(round(length*SR))/SR
    x = np.zeros(len(t))
    for start,freq,decay,loud in events:
        z = np.maximum(0,t-start)
        x += loud*(sin(TAU*freq*z)+.34*sin(2.54*TAU*freq*z))*exp(-z/decay)
    if noise is not None:
        lo,hi,env = noise
        x += air(len(t),lo,hi)*env(t)
    render(name,x*np.clip(t/.001,0,1)*np.clip((length-t)/.023,0,1),level,False)


if __name__=='__main__':
    effect('desk_on',1.,-21,[(.01,330,.105,.66),(.096,494,.117,.5),(.183,659,.17,.46),(.36,988,.2,.22)])
    effect('key_tap',.143,-20,[(0,381,.015,.76),(.048,677,.021,.36)],(750,4700,lambda t:.29*exp(-t*83)+.15*exp(-abs(t-.05)*150)))
    effect('ui_click',.112,-20,[(0,687,.016,.65),(.012,1030,.025,.29)])
    effect('step_rug',.29,-20,[(0,115,.062,.62)],(155,930,lambda t:exp(-16*t)))
    effect('drawer_slide',.374,-20,[(0,173,.026,.5),(.256,138,.037,.68),(.27,253,.026,.33)],
           (127,680,lambda t:.27*(1+sin(62*t)*.23)*np.sin(t*np.pi/.374)**2))
    effect('needle',.61,-23,[(.012,120,.046,.64),(.026,399,.021,.52),(.152,820,.016,.17),(.358,380,.012,.18)],
           (600,4900,lambda t:.08*exp(-t*3)))
    effect('flask',.39,-21,[(0,1283,.089,.44),(.021,1918,.063,.27),(.014,344,.02,.27)])
    effect('paper_sleeve',.43,-20,[(.23,211,.027,.13)],
           (650,3456,lambda t:.31*(1+sin(59*t)*.26)*np.sin(t*np.pi/.43)**2))
    for args in [('bedroom',93,1450),('hallway',125,460),('halloween',110,739),
                 ('potion_pantry',82,495),('parlour',97,628),('aquarium',128,1046),('deep',50,203)]:
        bed(*args)
    song('bgm_bedroom',74,[(38,3),(41,4),(36,4),(43,4),(38,3),(45,3),(41,4),(36,4)],[
        [(0,65),(1.5,69),(3.5,67)],[(0,65),(2.5,60)],[(.5,64),(2,67),(3,72)],[(.5,71),(2,67)]],'rain')
    song('bgm_aquarium',65,[(35,3),(38,4),(40,3),(42,3),(43,4),(38,4),(40,3),(35,3)],[
        [(.75,66),(2.5,73)],[(0,74),(2,69),(3.5,66)],[(1.5,67),(2,71)],[(0,66),(2,61)]],'water')
