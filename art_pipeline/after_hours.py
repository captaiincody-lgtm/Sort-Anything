"""Original seamless instrumental loops for AliceOS. Run with Blender 3.6 -b -P."""
from pathlib import Path
import tempfile
import wave
import aud
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
SR = 32000
TAU = 2 * np.pi
sin, exp = np.sin, np.exp


def render(name, samples, rms=-19, ogg=True):
    samples = samples - samples.mean(axis=0)
    samples = samples * (10**(rms/20) / (np.mean(samples**2)**.5 + 1e-9))
    samples = .9 * np.tanh(samples / .9)
    channels = 1 if samples.ndim == 1 else samples.shape[1]
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / 'input.wav' if ogg else OUT / (name+'.wav')
        with wave.open(str(path), 'wb') as f:
            f.setparams((channels, 2, SR, 0, 'NONE', ''))
            f.writeframes((samples*32767).astype('<i2').tobytes())
        if ogg:
            aud.Sound(str(path)).write(str(OUT / (name+'.ogg')), SR, channels,
                aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 112000, 4096)
    print(name, round(len(samples)/SR, 2), 'seconds')


def voice(kind, midi, seconds, rng):
    t = np.arange(round(seconds*SR)) / SR
    f = 440 * 2**((midi-69)/12)
    x = TAU*f*t
    fade = np.minimum(1, (seconds-t)/.035) * np.minimum(1, t/.004)
    if kind == 'kick':
        y = sin(314*t+21*(1-exp(-45*t)))*exp(-10*t)
    elif kind in ('hat','snare','rim'):
        n = rng.standard_normal(len(t))
        y = (n - np.roll(n, 1))*.22*exp(-t*(43 if kind=='hat' else 18))
        if kind == 'snare':
            y += .44*sin(1170*t+4*sin(35*t))*exp(-20*t) + .45*n*exp(-14*t)
        if kind == 'rim':
            y += sin(2190*t)*exp(-52*t)
    elif kind == 'pad':
        y = sum(sin(r*x+v*sin(t*5)) for r,v in [(1,.14),(.995,-.25),(2.004,.16)])*.32
        y *= (1-exp(-3*t))*np.minimum(1,(seconds-t)/.65)
    elif kind == 'bell':
        y = (sin(x)+.32*sin(x*2.01)*exp(-4*t)+.17*sin(x*4.08)*exp(-9*t))*exp(-2*t)
    elif kind == 'keys':
        y = sin(x+.86*sin(x*2)*exp(-6*t))*exp(-2.7*t)
    elif kind == 'bass':
        y = np.tanh(1.4*sin(x)+.46*sin(x*2)+.28*sin(x*3)*exp(-5*t))*exp(-1.3*t)
    elif kind == 'fuzz':
        y = np.tanh((sin(x)+.6*sin(1.499*x)+.42*sin(2.005*x))*2.2)*exp(-2.6*t)
    else:
        y = (sin(x+.9*sin(x)*exp(-3*t)+.17*sin(32*t))+.35*sin(x*1.005))*exp(-2*t)
    return fade*y


def song(name, bpm, roots, melody, style):
    rng = np.random.default_rng(bpm)
    beat = 60/bpm
    bars = 16
    mix = np.zeros((round(beat*4*bars*SR),2))
    def note(at, timbre, pitch, length, level, pan=0):
        y = voice(timbre, pitch, length*beat, rng) * level
        start = round(at*beat*SR)
        mix[(np.arange(len(y))+start) % len(mix)] += y[:,None]*np.sqrt([1-pan,1+pan])
    for b in range(bars):
        at = b*4
        root, third = roots[b%len(roots)]
        chord = [root+12,root+12+third,root+19,root+26]
        airy = style in ('dream','water','rain')
        for j, key in enumerate(chord):
            note(at+j*.022,'pad',key,5.6,.28 if airy else .18,(-1)**j*.55)
        if style=='water':
            note(at,'pad',root,5.5,.45)
        elif airy:
            note(at,'bass',root,2.7,.44)
            note(at+3,'keys',root+7,.98,.25)
        else:
            pattern = {'wave':[0,2,3,4,6,7], 'punk':[0,1,2,4,5,6,7], 'pop':[0,3,4,6]}[style]
            for j in pattern:
                note(at+j/2,'bass',root+(12 if j in (3,5) else 0),.49,.52)
                if style=='punk':
                    for side in (-1,1):
                        note(at+j/2+.02*side,'fuzz',root+12+.05*side,.52,.16,side*.72)
        if style not in ('water','rain') and b not in (8,15):
            for j in ([0,1,2,3] if style=='wave' else [0,1.5,2.75]):
                note(at+j,'kick',0,.65,.78 if not airy else .42)
            for j in (1,3):
                note(at+j,'rim' if airy else 'snare',0,.45,.41)
            for j in range(8):
                note(at+j*.5+.035*(j%2),'hat',0,.26,.19 if j%2 else .11,.37)
        if style!='punk' and (b%4!=3 or b>7):
            for j,k in enumerate([0,2,1,2,3,1,2,1]):
                if airy and j%2: continue
                note(at+j*.5,'bell' if style=='pop' else 'keys',chord[k]+(12 if not airy else 0),
                     1.4,.125 if not airy else .23,(-1)**j*.4)
        phrase = melody[b%4]
        for j,(offset,key) in enumerate(phrase):
            if b%8==7 and j>0: break
            length = (phrase[j+1][0] if j+1<len(phrase) else 4) - offset
            pitch = key + (12 if 8<=b<12 and key<72 else 0)
            note(at+offset, 'bell' if airy or style=='pop' else 'lead', pitch,
                 length+(.87 if airy else .13),.33 if airy else .28,-.08)
            if 12<=b<15:
                note(at+offset,'keys',pitch-12,length,.20,.25)
    for delay, amount in [(.75,.17),(1.5,.09),(2.25,.05)]:
        mix += np.roll(mix[:,::-1],round(delay*beat*SR),axis=0)*amount
    render(name,mix)


if __name__ == '__main__':
    song('mix_lace',126,[(38,3),(34,4),(41,4),(36,4)],[
        [(0,69),(.75,72),(1.5,74),(3,69)],[(.5,65),(1,69),(2.5,67)],
        [(0,69),(1.5,72),(2,77),(3,76),(3.5,72)],[(0,67),(1,64),(2.5,67),(3.5,69)]],'wave')
    song('mix_bus',156,[(40,3),(36,4),(43,4),(38,4)],[
        [(0,71),(.5,71),(1.5,67),(2,64),(3,67)],[(0,72),(1.5,71),(2,67),(3.5,64)],
        [(0,62),(.75,67),(1.5,71),(2.5,74),(3,71)],[(.5,69),(1,66),(2,62),(3,66)]],'punk')
    song('mix_moth',82,[(45,3),(41,4),(36,4),(40,3),(38,3),(41,4),(45,3),(40,3)],[
        [(.5,72),(2,71),(2.5,69)],[(0,64),(1.5,65),(3,69)],
        [(0,67),(1.5,64),(2.5,60),(3,64)],[(0,59),(2,64)]],'dream')
    song('mix_cherry',112,[(36,4),(40,3),(41,4),(43,4)],[
        [(0,76),(.75,74),(1,72),(2.5,67),(3,72)],[(.5,71),(1,67),(2,64),(3.5,67)],
        [(0,69),(1,72),(1.5,76),(2,77),(3.5,76)],[(0,74),(1,71),(2.5,67)]],'pop')
