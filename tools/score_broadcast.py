"""Render the original news theme, button tones, surf and stamp. Standard library only."""
from math import pi, sin, exp, tanh, sqrt
from random import Random
from pathlib import Path
from array import array
from functools import lru_cache
import wave

OUT = Path(__file__).resolve().parents[1] / 'assets' / 'broadcast'
OUT.mkdir(exist_ok=True, parents=True)
R = 24000
TAU = 2*pi
rng = Random(5841)


def save(name, samples, gain=1):
    with wave.open(str(OUT / (name+'.wav')), 'wb') as w:
        w.setparams((1, 2, R, 0, 'NONE', 'not compressed'))
        w.writeframes(array('h', (round(30200*tanh(x*gain)) for x in samples)).tobytes())


@lru_cache(None)
def note(midi, length, instrument='keys'):
    f = 440 * 2**((midi-69)/12)
    samples = []
    for i in range(round(R*length)):
        t = i/R
        x = TAU*f*t
        attack = min(t*150,1)
        fade = min((length-t)*15,1)
        if instrument=='keys':
            y = sin(x+sin(2*x)*.68*exp(-10*t))+.28*sin(2.001*x)+.16*sin(x*.998)
            y *= exp(-3.8*t)
        elif instrument=='bass':
            y = sin(x+.1*sin(2*x))+.33*sin(2*x)+.23*sin(3*x)*exp(-13*t)
            y *= exp(-2.8*t)
        else:
            y = sin(x+.04*sin(t*31))+.28*sin(3.02*x)*exp(-10*t)+.13*sin(4*x)
            y *= exp(-6*t)
        samples.append(y*fade*attack)
    return samples


def layer(track, at, values, gain):
    start=round(at*R)
    for i,x in enumerate(values):
        track[(start+i)%len(track)]+=x*gain


def noise(length, low=.2, high=.04):
    a=b=0
    for _ in range(round(R*length)):
        v=rng.uniform(-1,1)
        a+=low*(v-a)
        b+=high*(a-b)
        yield a-b


def drums():
    kick=[sin(TAU*(50*t+.95*(1-exp(-162*t))))*exp(-14*t) for t in (i/R for i in range(6200))]
    clap=[exp(-24*(i/R))*(v+.24*sin(TAU*178*i/R)) for i,v in enumerate(noise(.24,.78,.2))]
    hat=[v*exp(-65*i/R) for i,v in enumerate(noise(.08,.96,.63))]
    return kick,clap,hat


def theme():
    beat = .5
    track=[0.0]*(R*32)
    chords=[(38,57,60,65,69),(43,59,62,65,69),(36,55,59,62,64),(45,55,59,60,64),
            (41,57,60,64,67),(43,59,62,65,69),(40,55,59,62,67),(45,55,61,64,70)]
    motifs=[[69,72,76,74,72],[71,69,67,62,64],[67,71,74,76,79],[76,74,72,69,67]]
    kick,clap,hat=drums()
    for bar in range(16):
        root,*chord=chords[bar%8]
        base=bar*2
        for hit in [0,1.54,2.5,3.5] if bar%4==3 else [0,1.54,2.5]:
            layer(track,base+hit*beat,kick,.37)
        for hit in [1,3]:
            layer(track,base+hit*beat,clap,.24)
        for i in range(8):
            layer(track,base+(i*.5+(i%2)*.035)*beat,hat,.14 if i%2 else .072)
        for hit,interval in [(0,0),(1.54,7),(2,12),(3,0),(3.54,7)]:
            layer(track,base+hit*beat,note(root+interval,.26,'bass'),.25)
        for hit in [0,.54,2.54]:
            for n,key in enumerate(chord):
                layer(track,base+hit*beat+n*.012,note(key,.88 if not hit else .38),.092)
        if bar in (3,7,15): continue
        motif=motifs[bar%4]
        for j,hit in enumerate([.5,1,1.54,2.54,3]):
            if bar in [4,5,6] and j in [0,1]: continue
            m=motif[j]-(12 if 8<=bar<=11 else 0)
            layer(track,base+hit*beat,note(m,.63,'bell'),.11)
            layer(track,base+hit*beat+.375,note(m,.57,'bell'),.026)
    save('bulletin',track,.9)


def effects():
    for name,keys in {'focus':[74],'step':[79,83,86],'accept':[72,79],'alarm':[54,61,54,61],
                      'success':[60,64,67,72,76,79,84],'fail':[67,64,62,55]}.items():
        dx=.055 if name=='accept' else .125
        snd=[0.]*(int(R*(dx*len(keys)+.45)))
        for j,key in enumerate(keys):
            layer(snd,j*dx,note(key,.11 if name=='focus' else .43,'bell'),.24)
        save(name,snd)
    save('stamp',[(v+sin(600*i/R)*.55)*exp(-23*i/R) for i,v in enumerate(noise(.38,.95,.27))],1.9)
    save('splash',[v*min(1,i/(.06*R))*exp(-2.8*i/R)*(1+.17*sin(26*i/R))
                   for i,v in enumerate(noise(1.8,.48,.052))],1.8)
    rumble=list(noise(2.4,.075,.004))
    save('blast',[(v*2.5+sin(245*i/R)*.5*exp(-8*i/R)+rumble[i]*2.4)*exp(-2.95*i/R)
                  for i,v in enumerate(noise(2.4,.29,.021))],1.12)


if __name__=='__main__':
    theme()
    effects()
