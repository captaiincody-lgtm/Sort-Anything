"""A late autumn evening on Alice's porch. Run in Blender 3.6 with -b -P."""
import sys
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from after_hours import SR, TAU, render

rng = np.random.default_rng(1703)
length = SR * 48
t = np.arange(length) / SR
f = np.fft.rfftfreq(length, 1/SR)


def rustle(lo, hi):
    # Shape periodic noise in the frequency domain to keep the loop continuous.
    spectrum = np.fft.rfft(rng.normal(size=length))
    spectrum /= (1 + (lo / np.maximum(f, 1))**4) * (1 + (f / hi)**4)
    y = np.fft.irfft(spectrum)
    return y / y.std()


def porch():
    hush = rustle(84, 220)
    mix = np.zeros((length, 2))
    for side in range(2):
        gust = .53 + .21*np.sin(TAU*t/12 + side*.31) + .19*np.sin(TAU*t/8 + side*.5)
        mix[:, side] = .33*hush + gust*(.39*rustle(90, 430) + .17*rustle(820, 3600))
        # Tree crickets, short trills with uneven rests.
        for frequency in [2566, 3949, 4613]:
            u = 1.1 + rng.uniform(0, 2)
            while u < 46:
                a = int(u*SR)
                local = t[:int(rng.uniform(.15,.47)*SR)]
                phase = TAU*local*(frequency + rng.uniform(-27,27)) + .8*np.sin(local*35)
                envelope = np.sin(np.pi*local/local[-1])**2 * (.5+.5*np.sin(137*local))**2
                mix[a:a+len(local), side] += .188*envelope*np.sin(phase)
                u += rng.uniform(1.1, 4.8)
    # Tires on a distant street, a single pass from right to left.
    for side in range(2):
        mix[:,side] += .47*rustle(124, 782)*np.exp(-((t-27+side*2)/2.35)**2)
    # A few brass chimes in a gust, no steady rhythm.
    for when, hz in [(3.94,831),(4.28,1245),(5.31,934),(16.6,1109),(34.89,831),(35.1,934),(38.25,622)]:
        a = int(when*SR)
        u = t[:SR*4]
        note = np.sin(TAU*hz*u)+.21*np.sin(TAU*hz*2.714*u)+.41*np.sin(TAU*(hz+1.8)*u)
        note *= (1-np.exp(-u*174))*np.exp(-u*2.19)
        mix[a:a+len(u)] += note[:, None]*np.array([.169,.11])
    render('air_porch', mix, -19)


if __name__ == '__main__':
    porch()
