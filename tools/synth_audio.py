#!/usr/bin/env python3
"""Original deterministic MeteorClad soundtrack/SFX. No samples or external music.
Build-time only: python3 + numpy + ffmpeg. All pitches and motifs authored here.
"""
import argparse
import math
import pathlib
import subprocess
import tempfile
import wave

import numpy as np

SR = 32000
SFX_SR = 22050
BPM = 144
BEAT = 60 / BPM
TAU = 2 * math.pi
rng = np.random.default_rng(271828)

def freq(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)

def times(seconds, sr=SR):
    return np.arange(max(1, round(seconds * sr)), dtype=np.float64) / sr

def env(t, seconds, attack=0.012, release=0.12):
    return np.minimum(1, t / max(attack, 1e-6)) * np.minimum(1, np.maximum(0, seconds-t) / max(release, 1e-6))

def tone(t, hz, harmonics=(1,), phase=0):
    return sum(a*np.sin(TAU*hz*(i+1)*t+phase) for i, a in enumerate(harmonics))

def add(dst, signal, at, pan=0, gain=1):
    # Wrap tails across the loop boundary; equal-power stereo.
    start = round(at*SR) % len(dst)
    if signal.ndim == 1:
        sig = np.column_stack((signal*math.sqrt((1-pan)/2), signal*math.sqrt((1+pan)/2)))
    else:
        sig = signal
    sig = sig * gain
    pos = 0
    while pos < len(sig):
        count = min(len(sig)-pos,len(dst)-start)
        dst[start:start+count] += sig[pos:pos+count]
        pos += count
        start=0

def pad(note, length, phase):
    t = times(length)
    hz = freq(note)
    # Slow detuned additive timbre, not sampled audio.
    left = tone(t,hz*0.998,(0.70,0.19,0.10,0.045),phase)
    right = tone(t,hz*1.002,(0.70,0.19,0.10,0.045),phase+0.27)
    breath = 0.84+0.16*np.sin(TAU*0.31*t+phase)
    e = env(t,length,0.55,0.85)*breath
    return np.column_stack((left*e,right*e))

def pluck(note, length=0.45, bright=1.0):
    t=times(length); hz=freq(note)
    base=0.75*np.sin(TAU*hz*t+0.9*np.exp(-14*t)*np.sin(TAU*hz*2*t))
    base+=0.23*np.sin(TAU*hz*2*t)*np.exp(-11*t)*bright
    base+=0.10*np.sin(TAU*hz*3*t)*np.exp(-23*t)*bright
    return base*env(t,length,0.006,0.08)*np.exp(-4.7*t)

def lead(note, length):
    t=times(length); hz=freq(note)
    phase=TAU*hz*t+0.36*np.sin(TAU*5.4*t)*(1-np.exp(-7*t))
    a=np.sin(phase)+0.32*np.sin(2*phase)+0.13*np.sin(3*phase)
    b=np.sin(phase*1.0015+0.13)+0.25*np.sin(2*phase*1.0015)
    e=env(t,length,0.035,0.18)*(.82+.18*np.exp(-3*t))
    return np.column_stack((a*e,b*e))

def bass(note):
    length=BEAT*0.235
    t=times(length); hz=freq(note)
    # Short gated, rolling offbeat synth, harmonics decay with the note.
    s=np.sin(TAU*hz*t)+0.38*np.sin(TAU*hz*2*t)*np.exp(-12*t)+0.18*np.sin(TAU*hz*3*t)*np.exp(-22*t)
    return s*env(t,length,0.004,0.018)*np.exp(-4*t)

def kick():
    t=times(0.21)
    phase=TAU*(48*t+100*(1-np.exp(-34*t))/34)
    return (np.sin(phase)+0.12*rng.uniform(-1,1,len(t))*np.exp(-100*t))*np.exp(-18*t)*env(t,.21,.002,.025)

def hat(open_hat=False):
    length=.14 if open_hat else .055
    t=times(length)
    n=rng.standard_normal(len(t))
    h=np.diff(n,prepend=n[0])*.33
    return h*np.exp(-(22 if open_hat else 64)*t)*env(t,length,.001,.018)

def clap():
    t=times(.16)
    n=rng.standard_normal(len(t))
    h=(n-np.roll(n,1))*.21
    pulses=sum(np.exp(-110*np.maximum(0,t-d))*(t>=d) for d in (0,.011,.024))
    return h*pulses*env(t,.16,.002,.03)

# D Dorian: D E F G A B C. Voicings and the melody below are original.
# Root MIDI notes, upper chord tones. Eight bars with a return to D.
HARMONY=[
 (38,(53,57,60,64)), (43,(55,59,62,65)),
 (40,(55,59,62,64)), (36,(52,55,59,62)),
 (38,(53,57,60,69)), (43,(55,59,62,69)),
 (45,(55,60,64,67)), (38,(53,57,62,64))
]
# (beat offset, MIDI, duration in beats): ascending and answering lines.
MOTIFS=[
 [(0.5,74,.75),(1.5,77,.5),(2.25,79,.5),(3.0,81,.75)],
 [(0.0,83,1.0),(1.5,81,.5),(2.25,79,.75),(3.25,77,.5)],
 [(0.0,76,.75),(1.0,79,.5),(2.0,83,.75),(3.0,86,.75)],
 [(0.0,84,1.0),(1.5,79,.75),(2.75,76,1.0)],
 [(0.5,74,.5),(1.25,77,.5),(2.0,81,.75),(3.0,86,.75)],
 [(0.0,83,.75),(1.0,86,.5),(2.0,88,.75),(3.0,86,.75)],
 [(0.0,84,.75),(1.0,81,.75),(2.25,79,.5),(3.25,76,.5)],
 [(0.0,77,.75),(1.0,79,.75),(2.0,74,1.75)]
]

def normalize(mix, target):
    peak=float(np.max(np.abs(mix)))
    if not np.isfinite(peak) or peak==0:
        raise RuntimeError("silent/non-finite mix")
    return mix*(target/peak)

def make_music(out):
    length=32*4*BEAT
    frames=round(length*SR)
    base=np.zeros((frames,2)); ascend=np.zeros_like(base)
    ambient=np.zeros((round(16*4*BEAT*SR),2))
    k=kick(); hats=[hat(False),hat(True)]; cl=clap()
    for bar in range(32):
        root,chord=HARMONY[bar%8]
        start=bar*4*BEAT
        for j,n in enumerate(chord):
            add(base,pad(n,4.9*BEAT,j*.37),start-.25*BEAT,gain=.034)
            if bar<16:
                add(ambient,pad(n,5.2*BEAT,j*.53),start-.35*BEAT,gain=.10)
                add(ambient,pad(n-12,5.2*BEAT,j*.39),start-.35*BEAT,gain=.045)
        for beat in range(4):
            at=start+beat*BEAT
            add(base,k,at,gain=.72)
            for off in (1,2,3):
                n=root+12 if (bar%4==3 and beat==3 and off==3) else root
                add(base,bass(n),at+off*BEAT/4,gain=.33)
            add(base,hats[1],at+BEAT*.5,pan=.32,gain=.11)
            if beat in (1,3): add(base,cl,at,pan=-.08,gain=.16)
            for off in (1,3):
                add(ascend,hats[0],at+off*BEAT/4,pan=-.33,gain=.055)
        # Original broken-chord sequence: not a loop copied from a record.
        order=(0,2,1,3,2,0,3,1,0,1,3,2,1,3,2,0)
        for step,j in enumerate(order):
            n=chord[j]+(12 if (step%4==3 or bar%8==6) else 0)
            p=pluck(n,.40,0.85)
            at=start+step*BEAT/4
            add(base,p,at,pan=(-.33 if step%2==0 else .33),gain=.105 if step%4==0 else .076)
            add(base,p,at+BEAT*.75,pan=(.48 if step%2==0 else -.48),gain=.025)
        for index,(offset,n,duration) in enumerate(MOTIFS[bar%8]):
            length2=duration*BEAT
            signal=lead(n,length2)
            at=start+offset*BEAT
            # Every eight bars changes the answer register, while phase stays locked.
            add(ascend,signal,at,gain=.24)
            add(ascend,signal,at+BEAT*.75,pan=.2,gain=.07)
            if bar>=16 and index%2==0:
                add(ascend,lead(n-12,length2),at,gain=.065)
            # Ambient has sparse bell-like shards, leaving space for menus.
            if bar<16 and index==0:
                bell=pluck(n,.8,.65)
                add(ambient,bell,at,pan=-.22,gain=.11)
                add(ambient,bell,at+BEAT*1.5,pan=.48,gain=.045)
    # No samples, clipping or per-frame synthesis. Both combat stems have equal length.
    write_ogg(out/"ambient.ogg",normalize(ambient,.64))
    write_ogg(out/"battle.ogg",normalize(base,.83))
    write_ogg(out/"ascend.ogg",normalize(ascend,.64))

def chirp(length, start, end, harmonics=0.22, noise=0, decay=4):
    t=times(length,SFX_SR)
    ph=TAU*(start*t+(end-start)*t*t/(2*length))
    s=np.sin(ph)+harmonics*np.sin(2*ph)+noise*rng.uniform(-1,1,len(t))
    return s*env(t,length,.003,min(.06,length*.4))*np.exp(-decay*t)

def chime(notes,length):
    t=times(length,SFX_SR); s=np.zeros_like(t)
    for i,n in enumerate(notes):
        d=.027*i; u=np.maximum(0,t-d)
        s+=(np.sin(TAU*freq(n)*u)+.22*np.sin(TAU*freq(n)*2.71*u))*np.exp(-5*u)*(t>=d)
    return s*env(t,length,.006,.06)

def make_sfx(out):
    cues={
      "edge":chirp(.17,1300,220,.32,.22,7),
      "dash":chirp(.22,160,1100,.18,.15,5),
      "halo":chime([62,69,74,77],.46),
      "reflect":chime([81,86,88],.23),
      "needler":chirp(.10,1400,520,.18,.07,13),
      "bloom":chirp(.22,480,220,.32,.12,6),
      "bloom_hit":chirp(.38,210,52,.42,.24,7),
      "fang":chirp(.36,110,36,.45,.16,3),
      "eye":chime([81,77],.13),
      "enemy":chirp(.13,540,210,.37,.13,10),
      "impact":chirp(.09,490,140,.27,.12,15),
      "hurt":chirp(.24,190,66,.45,.17,6),
      "death":chirp(.19,290,80,.22,.16,12),
      "pickup":chime([79,83],.14),
      "buy":chime([74,81,86],.26),
      "select":chime([76,79],.15),
      "reject":chirp(.14,305,210,.12,.04,10),
      "reward":chime([62,69,74,81,86],.61),
      "gameover":chime([74,69,65,62],1.10)
    }
    for name,s in cues.items():
        write_wav(out/(name+".wav"),normalize(s,.68),SFX_SR)

def write_wav(path,mix,sr):
    mix=np.asarray(mix)
    channels=1 if mix.ndim==1 else mix.shape[1]
    data=np.round(np.clip(mix,-1,1)*32767).astype("<i2")
    with wave.open(str(path),"wb") as f:
        f.setnchannels(channels); f.setsampwidth(2); f.setframerate(sr)
        f.writeframes(data.tobytes())

def write_ogg(path,mix):
    with tempfile.TemporaryDirectory() as d:
        wav=pathlib.Path(d)/"track.wav"
        write_wav(wav,mix,SR)
        subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(wav),
                        "-c:a","libvorbis","-q:a","3",str(path)],check=True)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--out",default="audio",type=pathlib.Path)
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    make_music(args.out); make_sfx(args.out)
    print("Original audio generated:",sum(p.stat().st_size for p in args.out.iterdir()),"bytes")
