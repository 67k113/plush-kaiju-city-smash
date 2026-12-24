"""Offline original foley bank. Run python tools/build_impacts.py with numpy/scipy.
No external recordings, assets or playback-time DSP dependencies.
"""
from pathlib import Path
import numpy as np
import scipy.signal as signal
from scipy.io import wavfile

FS=48000
DEST=Path(__file__).resolve().parents[1]/"assets"/"foley"
DEST.mkdir(exist_ok=True,parents=True)
TAU=2*np.pi

def band(x,lo,hi):
    return signal.sosfilt(signal.butter(2,[lo,hi],fs=FS,btype="bandpass",output="sos"),x)

def noise(t,lo,hi):
    a=band(rng.standard_normal(t.size),lo,hi)
    return a/(1e-12+a.std())

def env(t,rise,decay):
    return -np.expm1(-t/rise)*np.exp(-t/decay)

def time(length):
    return np.arange(round(FS*length))/FS

def delayed(x,dt):
    pos=round(FS*dt)
    return np.pad(x,(pos,0))[:len(x)]

def stone(t,depth,granular=False):
    # Each fragment rolls a little lower and softer on its next bounce.
    x=np.zeros(t.shape)
    for i in range(36 if granular else 17):
        delay=.007+min(.56,rng.exponential(.125 if granular else .068))
        f=rng.uniform(180,1270)/depth
        amp=rng.uniform(.025,.13)*np.exp(-delay*3.4)
        length=rng.uniform(.008,.051)
        for j in range(2 if i%3==0 else 1):
            a=time(length*3.)
            partial=(np.sin(TAU*f*a)+.52*np.sin(TAU*1.695*f*a)+.33*noise(a,640.,5100.))
            hit=partial*env(a,.0005,length*.37)
            place=round(FS*delay)
            if place+len(a)<len(t): x[place:place+len(a)]+=amp*hit
            delay+=rng.uniform(.026,.125)
            f*=.89
            amp*=.58
    return x

def impact(t,weight,variation):
    # Elastic first contact, then the resonating floor and a delayed
    # shearing wave. The bass path stays identical in both channels.
    depth=.85+.35*weight
    fundamental=(69.-weight*24.)*(1.+variation*.036)
    tau=.010+.008*weight
    freq=fundamental+(127.+23.*variation)*np.exp(-t/tau)+7.*np.exp(-t/.13)
    phase=TAU*np.cumsum(freq)/FS
    body=(np.sin(phase)+.36*np.sin(2.*phase+.27)+.175*np.sin(3.*phase+.46))
    body*=env(t,.0012,.071+.064*weight)
    # Deeper delayed wall mode and a strong audible harmonic on small speakers.
    modal=np.zeros_like(t)
    for f,g,l in [(48,.54,.147),(94,.39,.11),(143,.31,.082),(225,.19,.067),(352,.084,.057)]:
        freq=(f/depth)*(1.+variation*.017)
        modal+=g*env(t,.003,l*depth)*np.sin(TAU*freq*t+rng.uniform(-.6,.6))
    modal=delayed(modal,.0117+.004*weight)
    edge=(noise(t,220.,1330.)*.38+noise(t,1220.,6400.)*.145)*env(t,.00035,.012)
    edge+=delayed(noise(t,180.,710.)*.30*env(t,.0007,.018),.010+.003*weight)
    air=noise(t,45.,190.)*env(t,.009,.082+.10*weight)
    splinter=noise(t,427.,3800.)*env(t,.004,.049+.025*weight)
    low=band(body+.68*modal+.215*air,29.,1900.)
    dry=low+edge+.129*splinter+stone(t,depth)
    # A short woody counterstroke distinguishes the two hands from the finisher.
    if variation<0: dry+=delayed(edge*.41,.026)
    if weight>.75:
        dry+=delayed(.39*edge+.21*body,.043+variation*.007)
        dry+=.052*noise(t,150.,910.)*env(t,.014,.184)
    return dry

def glass(t):
    # Separate shards instead of one ringing oscillator on every hit.
    x=.123*noise(t,1200.,8300.)*env(t,.002,.077)
    for i in range(55):
        f=round(rng.uniform(1410.,6640.))
        delay=min(rng.exponential(.099),.412)
        decay=rng.uniform(.01,.068)
        a=time(decay*4.)
        hit=(np.sin(TAU*f*a)+.3*np.sin(TAU*f*1.65*a))*env(a,.00036,decay)
        start=round(FS*delay)
        if start+len(a)<len(x):
            x[start:start+len(a)]+=rng.uniform(.013,.087)*hit*np.exp(-delay*4.2)
    return delayed(x,.008)

def breakage(t):
    x=stone(t,1.34,True)
    return .67*x+(.16*noise(t,104.,561.)+.068*noise(t,370.,6100.))*env(t,.004,.094)

def wind(t):
    phase=1.-np.abs(t-.091)/.085
    edge=np.exp(-((t-.103)/.028)**2)
    return noise(t,130.,763.)*np.maximum(phase,0.)**1.9+.35*noise(t,950.,4010.)*edge+edge*np.sin(TAU*(196.-447.*t)*t)*.23

def groan(t):
    # Different girder modes rise under load, then bend down as the deck gives.
    resonance=np.zeros_like(t)
    for f in [74.,113.,202.,324.,476.,690.]:
        bend=1.+.165*np.sin(t*6.6)+noise(t,6.,17.)*.018-.26*t
        phase=TAU*f*np.cumsum(bend)/FS
        resonance+=(74./f)**.64*np.sin(phase+1.3*np.sin(phase*1.37))*env(t,.091,.21)
    return resonance+noise(t,72.,460.)*env(t,.046,.26)*.38

def room(x,t):
    # Pavement and two facades, followed by a diffuse low-passed return.
    ir=np.zeros_like(t)
    for dt,g in [(.019,.18),(.042,.146),(.065,-.118),(.108,.082),(.182,.047),(.219,-.026)]:
        pos=round(FS*(dt+rng.uniform(-.002,.003)))
        if pos<len(ir): ir[pos]=g
    ir+=noise(t,155.,2770.)*.004*env(t,.047,.115)
    return signal.fftconvolve(band(x,134.,4700.),ir)[:len(t)]

def render(key,fn,duration,drive,*args):
    global rng
    rng=np.random.default_rng(sum((i+3)*ord(c) for i,c in enumerate(key))+5187)
    t=time(duration)
    dry=fn(t,*args)
    dry=band(dry,28.,14500.)
    dry/=np.percentile(np.abs(dry),99.93)+1e-9
    stereo=np.stack([np.tanh(drive*(dry+room(dry,t)*.65)) for _ in range(2)],axis=-1)
    stereo*=np.minimum(1.,t/.00065)[:,None]*np.minimum(1.,(duration-t)/.031)[:,None]
    stereo*=.84/np.max(np.abs(stereo))
    wavfile.write(DEST/(key+".wav"),FS,np.int16(np.round(stereo*32767.)))
    print(key, round(20.*np.log10(np.sqrt(np.mean(stereo**2))),1), "dB RMS")

if __name__=="__main__":
    render("cross",impact,.498,1.85,.33,-.73)
    render("jab",impact,.451,1.80,.19,.62)
    render("hammer",impact,.853,2.04,.95,.13)
    render("sweep",impact,.764,1.95,.87,-.78)
    render("belly",impact,1.03,2.11,1.08,.73)
    render("tether",impact,.618,1.89,.68,.53)
    render("glass_a",glass,.716,1.32)
    render("glass_b",glass,.710,1.28)
    render("gravel_a",breakage,.706,1.40)
    render("gravel_b",breakage,.689,1.37)
    render("strain",groan,.87,1.15)
    render("whoosh",wind,.158,1.55)
