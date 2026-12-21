"""After the Last Customer. A looping 32-bar miniature for the Moon & Moth."""
from pathlib import Path
from functools import lru_cache
import math
import wave
import numpy as np

SR = 32000
BEAT = .75
SIZE = round(SR*32*3*BEAT)


@lru_cache(None)
def voice(key, pitch):
    # Deliberately separate partial envelopes so the mallet dies before the bell.
    duration, rise, decay, harmonics = {
        'felt': (3.3,.010,1.76,[(1,1.),(1.998,.21),(3.012,.105),(4.03,.08),(6.09,.034)]),
        'harp': (2.8,.007,2.48,[(1,.84),(2,.44),(3,.20),(4,.094),(5,.037)]),
        'glass': (4.4,.018,1.23,[(1,.89),(2.007,.19),(2.98,.042),(4.055,.142),(6.75,.035)]),
        'bow': (3.8,.58,.47,[(1,.79),(2,.31),(3,.22),(4,.112),(5,.073),(6,.036)]),
        'reed': (2.45,.24,.94,[(1,.82),(2,.024),(3,.11),(5,.055)]),
    }[key]
    t = np.arange(round(duration*SR))/SR
    f = 440.*2**((pitch-69)/12)
    angle = math.tau*f*t
    body = np.zeros_like(t)
    for n,(ratio,weight) in enumerate(harmonics):
        sway = (.009 if key=='bow' else .0028)*f/20*np.sin(math.tau*4.36*t)
        partial = ratio*(angle+sway)
        tone = .78*np.sin(partial)+.22*np.sin(partial*1.00165)
        body += weight*tone*np.exp(-t*decay*(1+.49*n))
    return body*(1-np.exp(-t/rise))*np.clip((duration-t)/.32,0,1)


def score(path):
    rng = np.random.default_rng(601)
    audio = np.zeros((SIZE,2))
    def note(beat,key,pitch,gain,pan):
        y = voice(key,pitch)*gain*rng.uniform(.91,1.04)
        start = round(SR*(beat*BEAT+rng.uniform(-.013,.013)))%SIZE
        n = min(SIZE-start,len(y))
        for i,amount in enumerate((1-pan,1+pan)):
            audio[start:start+n,i] += math.sqrt(amount)*y[:n]
            audio[:len(y)-n,i] += math.sqrt(amount)*y[n:]

    # Four eight-bar phrases. The last statement leaves the high melody unfinished.
    chords = [
        (38,53,57,64),(34,50,57,62),(41,53,57,60),(36,52,55,62),
        (31,50,58,65),(38,53,57,64),(34,53,57,62),(33,52,55,61),
        (38,53,57,62),(36,52,57,64),(34,50,53,60),(41,48,57,60),
        (43,53,58,62),(40,50,55,58),(33,52,57,62),(33,52,55,61),
        (41,48,57,64),(40,48,55,60),(38,53,57,60),(36,52,57,64),
        (34,50,57,65),(31,50,58,62),(36,52,58,62),(36,52,55,60),
        (38,53,57,64),(34,50,53,57),(31,50,58,62),(33,52,55,61),
        (38,50,57,65),(34,53,57,60),(33,52,55,62),(33,52,55,61)]
    tune = [
        [69,76,77],[76,74],[72,69],[67],[70,74,77],[76,69],[65,69,74],[73],
        [74],[72,76],[77,74,72],[69],[70,77],[76,74],[69,64],[67,73],
        [72,76,81],[79,76],[77,72,69],[67],[65,69,72],[74,70],[67,72,74],[76],
        [69,76,77],[76,74],[70,67],[69,73],[74,69],[65,60],[64,62],[]]
    for bar, (bass,low,mid,high) in enumerate(chords):
        b = 3*bar
        note(b,'felt',bass,.32,-.07)
        note(b,'bow',bass+12,.145,.29)
        if 8<=bar<24:
            note(b+.08,'bow',mid,.09,-.45)
        for j,tone in enumerate([low,mid,high,mid,low] if 8<=bar<24 else [low,mid,high]):
            note(b+.47+.5*j,'harp',tone,.104 if j!=1 else .085,-.39)
        for j,tone in enumerate(tune[bar]):
            when = b+([0,1.48,2.] if bar%2==0 else [.0,1.,2.5])[j]
            note(when,'reed' if 8<=bar<16 else 'felt',tone,.17,.18)
            if j==0 and bar%4 in (0,2) or j==2:
                note(when+.03,'glass',tone+12,.078,.47)
        if bar in [3,11,19,27]:
            note(b+2.5,'glass',high+12,.048,-.56)
    # Circular reflections keep the room tail alive across the loop seam.
    dry = audio.copy()
    for delay,amount in [(.037,.13),(.081,.096),(.183,.075),(.375,.122),(.56,.058),(.75,.047),(1.125,.031)]:
        audio += np.roll(dry[:,::-1],round(delay*SR),axis=0)*amount
    audio /= np.max(np.abs(audio))/.74
    print('seconds',SIZE/SR,'peak',np.max(np.abs(audio)),'RMS dB',10*np.log10(np.mean(audio**2)),'seam',audio[0]-audio[-1])
    with wave.open(str(path),'wb') as out:
        out.setparams((2,2,SR,0,'NONE','NONE'))
        out.writeframes((audio*32767).astype('<i2').tobytes())
    voice.cache_clear()


if __name__=='__main__':
    score(Path(__file__).resolve().parents[1]/'assets/audio/bookshop_theme.wav')
