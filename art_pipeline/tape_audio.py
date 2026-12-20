"""Nine-second tape motor, relay, floorboards and closing rush. Blender -b -P."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from room_tones import air, np, render, SR, TAU, sin, exp

t = np.arange(9*SR)/SR
floor = air(len(t),60,280)
hiss = air(len(t),3400,9200)
signal = .05*hiss + .08*floor + .07*sin(60*TAU*t) + .04*sin(121*TAU*t)
for i,at in enumerate([.03,2.45,4.68,6.39,7.96,8.26,8.51,8.72,8.88]):
    z = np.maximum(t-at,0.)
    decay = exp(-19*z)*np.minimum(z*300,1.)
    signal += decay*(.25+i*.042)*(sin(TAU*(85+5*i)*z)+floor*.7+.15*hiss)
signal += (.36*floor+.17*air(len(t),300,1350)+.12*hiss)*np.clip(t-7.93,0,1)**3
signal += .35*sin(TAU*(65*t+21*np.maximum(t-7.85,0)**2))*np.clip(t-7.9,0,1)
render('hall_cam',signal*np.minimum(t*26,1.)*np.minimum(1.,(9-t)*260),-25)
