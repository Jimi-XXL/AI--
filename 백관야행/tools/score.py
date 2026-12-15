"""Render the original score. Development only. Run with Python, numpy, scipy and ffmpeg from root."""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write

SR = 32000
rng = np.random.default_rng(815)
def t(sec):
    return np.arange(round(SR * sec)) / SR

def noise(x, lo, hi):
    signal = sosfilt(butter(2, [lo, hi], fs=SR, btype="band", output="sos"), rng.normal(size=len(x)))
    return signal / np.max(abs(signal))

def sin(x):
    return np.sin(2*np.pi*x)

def save(name, a, peak=.7, loop=False):
    data = (32766 * peak * a / max(.01, abs(a).max())).astype(np.int16)
    if loop:
        subprocess.run(["ffmpeg","-loglevel","error","-y","-f","s16le","-ar",str(SR),"-ac","1","-i","-",
                        "-c:a","libvorbis","-q:a","4",f"audio/{name}.ogg"],input=data.tobytes(),check=True)
    else:
        write(Path("audio") / (name+".wav"), SR, data)

def pluck(f):
    x = t(3.4)
    phase = f*x - .024*np.exp(-x*42) + .003*sin(x*4)
    return (1-np.exp(-x*800))*(sum(sin(phase*k*(1+.0003*k*k))*np.exp(-x*(1.45+.88*k))/k
                       for k in [1,2,3,5,7])+.15*noise(x,1800,5000)*np.exp(-x*60))

def drum(f):
    x = t(1.6)
    return (1-np.exp(-x*800))*(sin(f*x - .52*np.exp(-x*44)) * np.exp(-x*6)
                       + .43*sin(f*x*1.53)*np.exp(-x*12) + .5*noise(x,200,2500)*np.exp(-x*50))

def echo(track):
    return sum(np.roll(track, round(SR*d))*v for d,v in [(0,1),(.179,.22),(.334,.18),(.49,.13),(.78,.1),(1.1,.065)])

x=t(.62)
for i,f in enumerate([296,367]):
    save('wood'+str(i),sum(g*sin(x*f*k)*np.exp(-x*d) for k,g,d in [(1,1,22),(1.54,.72,29),(2.7,.34,42),(4.9,.33,90)])
         +1.2*noise(x,320,4300)*np.exp(-x*110))
save('step',pluck(587)[:SR])
save('seal',pluck(294)+.76*pluck(440)+.48*pluck(698))
save('impact',drum(68))
save('boom',drum(44)+.38*drum(77))
save('warning',pluck(196)[:SR]+pluck(207)[:SR])
x=t(.32)
save('wind',noise(x,460,3600)*np.power(np.sin(x*np.pi/.32),3))
save('hit',noise(x,200,6500)*np.exp(-x*15)+sin(x*112-1.6*np.exp(-x*45))*np.exp(-x*18))
x=t(12)
rain=noise(x,320,7000)+noise(x,70,780)*.46
for _ in range(530):
    at=rng.integers(0,len(x)-4800)
    d=t(.15)
    rain[at:at+len(d)] += sin(d*rng.uniform(600,2900)*(1+.9*d))*np.exp(-d*68)*rng.uniform(.05,.38)
save("rain",rain,.56,True)

# 16 bars at 90 bpm. All layers share a clock, including when inaudible.
x=t(64*2/3)
def put(track,beat,a,gain):
    idx=(np.arange(len(a))+round(beat*SR*2/3)) % len(track)
    track[idx]+=a*gain
theme,run,battle=[np.zeros_like(x) for _ in range(3)]
for bar,f in enumerate([73.416,65.406,58.27,55,73.416,87.307,65.406,55]):
    d=t(7.2)
    env=np.sin(d*np.pi/7.2)**2
    put(theme,bar*8,env*(sin(f*d)+.41*sin(f*2.003*d)+.37*sin(f*3*d)),.29)
    put(battle,bar*8,env*sum(sin(f*k*d+.043*sin(d*4.6))/k for k in range(1,10)),.43)
notes = [0,3,5,7,10,12,15,17,19]
for bar,phrase in enumerate([[3,5,6,5,3],[2,3,1],[0,2,3,1],[0,-1,0],[3,5,7,6,5],[7,6,5,3],[2,3,2,1],[0,1,0]]):
    for beat,n in zip([0,1.5,2,4.5,5],phrase):
        f=146.832*2**((notes[n] if n>=0 else -2)/12)
        put(theme,bar*8+beat,pluck(f),.53)
        if beat==0:
            d=t(4.8)
            put(theme,bar*8+2,np.sin(np.pi*d/4.8)**2*(sin(f*2*d+.044*sin(d*4.9))+.23*noise(d,1300,4000)),.085)
    for beat,g in [(0,1),(1.5,.34),(2,.68),(3.5,.31),(4,.84),(6,.62),(7.5,.4)]:
        put(run,bar*8+beat,drum(75 if g>.5 else 122),g)
    for j in range(16):
        put(battle,bar*8+j/2,pluck([146.832,220,293.66,349,440][(j+bar)%5])[:10660],.29 if j%2 else .5)
        if j%4 in [0,3]:
            put(battle,bar*8+j/2,drum(52),.85 if j%2==0 else .49)
for name,track in zip(['theme','run','battle'],[theme,run,battle]):
    save(name,echo(track),.78,True)
