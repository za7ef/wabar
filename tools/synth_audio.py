# Procedural audio for Wabar. Everything is generated from math here (no samples), so it is original.
import numpy as np, wave
SR=22050; rng=np.random.default_rng(7)
def save(name,x,loop=False):
    x=np.asarray(x,dtype=np.float64)
    if loop:  # crossfade tail into head for seamless loop
        n=int(0.5*SR); f=np.linspace(0,1,n)
        x[:n]=x[:n]*f+x[-n:]*(1-f); x=x[:-n]
    m=np.max(np.abs(x)) or 1; x=x/m*0.89
    with wave.open(f'audio/{name}.wav','wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR)
        w.writeframes((x*32767).astype('<i2').tobytes())
def t(d): return np.arange(int(d*SR))/SR
def lp(x,a):  # one-pole lowpass, a in (0,1) smaller=darker
    y=np.empty_like(x); s=0.0
    for i,v in enumerate(x): s+=a*(v-s); y[i]=s
    return y
def lpf(x,cut):  # fft lowpass
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);X[f>cut]=0;return np.fft.irfft(X,len(x))
def bpf(x,lo,hi):
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);X[(f<lo)|(f>hi)]=0;return np.fft.irfft(X,len(x))
def env(n,a,r):
    e=np.ones(n);A=int(a*SR);R=int(r*SR)
    if A: e[:A]=np.linspace(0,1,A)
    if R: e[-R:]*=np.linspace(1,0,R)**2
    return e
def reverb(x,decay=0.5,taps=((0.031,.5),(0.047,.4),(0.071,.3),(0.113,.25),(0.17,.18))):
    y=x.copy()
    for d,g in taps:
        k=int(d*SR); y[k:]+=x[:-k]*g*decay*2
    return y
def slow(d,rate): return np.interp(t(d),np.linspace(0,d,int(d*rate)+2),rng.uniform(0,1,int(d*rate)+2))
noise=lambda d: rng.standard_normal(int(d*SR))

# ---------- ambience ----------
D=24
w=bpf(noise(D),150,900)*(0.4+0.6*slow(D,0.4)); w+=0.4*bpf(noise(D),900,2600)*slow(D,0.7)**3
crick=np.zeros(int(D*SR))
for s in rng.uniform(1,D-2,9):
    i=int(s*SR); n=int(0.6*SR); tt=t(0.6)
    crick[i:i+n]+=0.06*np.sin(2*np.pi*4300*tt)*(np.sin(2*np.pi*28*tt)>0.3)*env(n,0.05,0.3)
save('amb_desert',w*0.5+crick,loop=True)
storm=bpf(noise(D),80,3000)*(0.6+0.4*slow(D,1.2))+0.5*bpf(noise(D),2000,6000)*slow(D,2)**2
save('amb_storm',storm,loop=True)
dr=0.5*np.sin(2*np.pi*55*t(D))*(0.6+0.4*slow(D,0.2))+0.3*lpf(noise(D),200)
for s in rng.uniform(0.5,D-1,14):
    i=int(s*SR);n=int(0.4*SR);tt=t(0.4);f=rng.uniform(900,1600)
    dr[i:i+n]+=0.25*np.sin(2*np.pi*f*tt*(1+0.6*tt))*np.exp(-tt*25)
save('amb_tunnel',reverb(dr,0.8),loop=True)

# ---------- footsteps ----------
for k in range(3):
    n=noise(0.22); e=np.exp(-t(0.22)*rng.uniform(14,20))
    save(f'step_sand_{k}',bpf(n,300,rng.uniform(2500,3500))*e)
    th=np.sin(2*np.pi*rng.uniform(90,130)*t(0.18))*np.exp(-t(0.18)*40)
    cl=bpf(noise(0.18),1500,5000)*np.exp(-t(0.18)*70)
    save(f'step_stone_{k}',reverb(th+0.6*cl,0.7))

# ---------- sfx ----------
d=0.9; tt=t(d)
shot=noise(d)*np.exp(-tt*9)+1.2*np.sin(2*np.pi*70*tt*np.exp(-tt*2))*np.exp(-tt*6)
save('rifle_fire',reverb(lpf(shot,4000),0.9))
rl=np.zeros(int(0.7*SR))
for s in (0.05,0.32,0.45):
    i=int(s*SR); c=bpf(noise(0.06),1200,6000)*np.exp(-t(0.06)*80); rl[i:i+len(c)]+=c
save('rifle_reload',rl)
save('rifle_empty',bpf(noise(0.08),2000,7000)*np.exp(-t(0.08)*90))
d=1.6;tt=t(d);f=180+60*np.sin(2*np.pi*3*tt)+rng.standard_normal(len(tt)).cumsum()*0.05
gr=np.sin(2*np.pi*np.cumsum(f)/SR)*(1+0.5*np.sin(2*np.pi*31*tt))+0.5*bpf(noise(d),300,2000)
save('ghoul_growl',lpf(gr,2500)*env(len(tt),0.2,0.6))
d=1.1;tt=t(d);f=600+900*tt+80*np.sin(2*np.pi*9*tt)
sc=np.sin(2*np.pi*np.cumsum(f)/SR)+0.4*np.sin(2*np.pi*np.cumsum(f*1.5)/SR)+0.5*bpf(noise(d),1000,5000)
save('ghoul_scream',reverb(sc*env(len(tt),0.05,0.5),0.6))
save('ghoul_hit',lpf(noise(0.3),1500)*np.exp(-t(0.3)*15)+np.sin(2*np.pi*90*t(0.3))*np.exp(-t(0.3)*20))
save('hurt',lpf(noise(0.4),900)*np.exp(-t(0.4)*10)+0.8*np.sin(2*np.pi*110*t(0.4)*(1-0.4*t(0.4)))*np.exp(-t(0.4)*8))
tt=t(0.5);save('pickup',(np.sin(2*np.pi*880*tt)+np.sin(2*np.pi*1318*tt)*(tt>0.08))*np.exp(-tt*7))
tt=t(4);fl=bpf(noise(4),200,1500)*(0.3+0.7*slow(4,6)**2)
save('lantern_loop',fl,loop=True)
save('lantern_toggle',bpf(noise(0.15),1500,6000)*np.exp(-t(0.15)*40)+0.6*bpf(noise(0.15),100,600)*np.exp(-t(0.15)*12))
tt=t(0.6);save('drink',sum(np.sin(2*np.pi*(300+200*k)*tt)*np.exp(-((tt-0.12*k)*30)**2) for k in range(4)))
tt=t(1.8);save('stinger',reverb(sum(np.sin(2*np.pi*f*tt) for f in (233,247,370))*np.exp(-tt*2)+bpf(noise(1.8),2000,6000)*np.exp(-tt*4),0.9))

# ---------- music (Hijaz flavor, D) ----------
hij=[293.66,311.13,369.99,392.0,440.0,466.16,523.25,587.33]
def pluck(f,d,decay=4):
    n=int(d*SR);p=int(SR/f);buf=rng.uniform(-1,1,p);out=np.empty(n)
    for i in range(n):  # Karplus-Strong (oud-like)
        out[i]=buf[i%p]; buf[i%p]=0.5*(buf[i%p]+buf[(i+1)%p])*0.996
    return out*np.exp(-t(d)*decay/4)
D=32;tt=t(D)
m=0.35*(np.sin(2*np.pi*73.42*tt)+0.5*np.sin(2*np.pi*110*tt))*(0.7+0.3*slow(D,0.15))
for k in range(16):
    s=k*2+rng.uniform(0,0.3); f=hij[rng.integers(0,8)]/ (2 if rng.random()<0.5 else 1)
    p=pluck(f,1.8); i=int(s*SR); m[i:i+len(p)]+=0.5*p[:len(m)-i]
save('music_explore',reverb(m,0.8),loop=True)
D=16;tt=t(D)
m=0.4*(np.sin(2*np.pi*73.42*tt)+np.sin(2*np.pi*77.78*tt))  # beating minor second
m+=0.3*np.sin(2*np.pi*155.56*tt)*(0.5+0.5*np.sin(2*np.pi*0.25*tt))
beat=np.zeros(len(tt))
for k in range(int(D/0.75)):
    i=int(k*0.75*SR);b=np.sin(2*np.pi*55*t(0.3))*np.exp(-t(0.3)*12);beat[i:i+len(b)]+=b[:len(beat)-i]
m+=0.8*beat+0.15*bpf(noise(D),3000,7000)*slow(D,0.5)
save('music_danger',reverb(m,0.6),loop=True)
D=12;tt=t(D)
m=0.3*np.sin(2*np.pi*73.42*tt)*np.sign(np.sin(2*np.pi*2.6*tt))
dr=np.zeros(len(tt));pat=[1,0,1,1,0,1,0,1]
for k in range(int(D/0.1875)):
    if pat[k%8]:
        i=int(k*0.1875*SR);b=(np.sin(2*np.pi*60*t(0.2))+0.4*bpf(noise(0.2),800,3000))*np.exp(-t(0.2)*18);dr[i:i+len(b)]+=b[:len(dr)-i]
for k in range(int(D/0.375)):
    i=int(k*0.375*SR);p=pluck(hij[[0,1,0,2,1,0,4,3][k%8]],0.35,8);m[i:i+len(p)]+=0.35*p[:len(m)-i]
save('music_chase',m+dr,loop=True)
tt=t(0.35); save('khanjar',bpf(noise(0.35),1500,7000)*np.sin(np.pi*np.clip(tt/0.2,0,1))**2)
