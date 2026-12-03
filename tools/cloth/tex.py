import numpy as np
from PIL import Image, ImageFilter
rng=np.random.default_rng(7)
# ---------------- خامات
S=1024
def wool():
    n=rng.normal(0,1,(S,S)); im=Image.fromarray(((n*30+128).clip(0,255)).astype('uint8')).filter(ImageFilter.GaussianBlur(1.2))
    a=np.asarray(im)/255.0
    streak=np.asarray(Image.fromarray((rng.normal(0,1,(S//8,S))*40+128).clip(0,255).astype('uint8')).resize((S,S),Image.BICUBIC).filter(ImageFilter.GaussianBlur(6)))/255.0
    return a*0.6+streak*0.4
w=wool()
base=np.array([0.20,0.13,0.08]); tan=np.array([0.62,0.47,0.30])
col=base[None,None,:]*(0.65+0.7*w[...,None])
U=np.linspace(0,1,S)[None,:].repeat(S,0); V=np.linspace(1,0,S)[:,None].repeat(S,1)
stripe=np.zeros((S,S))
for c0 in [0.0,0.07,0.36,0.5,0.64,0.93,1.0]:
    stripe=np.maximum(stripe,(np.abs(U-c0)<0.006).astype(float))
edge=((U<0.03)|(U>0.97)).astype(float)
m=np.clip(stripe*0.8+edge,0,1)[...,None]
col=col*(1-m)+tan*(0.75+0.5*w[...,None])*m
alpha=np.ones((S,S))
fr=V<(0.025+0.02*np.asarray(Image.fromarray((rng.random((1,S))*255).astype('uint8')).resize((S,S)))/255.0)
alpha[fr & (rng.random((S,S))<0.55)]=0
col[V<0.05]*=0.8
Image.fromarray(np.dstack([col.clip(0,1)*255,alpha*255]).astype('uint8'),'RGBA').save('mishlah_tex.png')
w2=wool(); cream=np.array([0.66,0.60,0.49])
c2=cream*(0.85+0.3*w2[...,None])
# حبكة خفيفة
weave=(np.sin(U*S*1.3)*np.sin(V*S*1.3))[...,None]*0.03
c2=c2+weave
a2=np.ones((S,S)); a2[(V>0.97)&(rng.random((S,S))<0.5)]=0
Image.fromarray(np.dstack([c2.clip(0,1)*255,a2*255]).astype('uint8'),'RGBA').save('shmagh_tex.png')

w3=wool(); th=np.array([0.60,0.52,0.42])
c3=th*(0.88+0.24*w3[...,None])
a3=np.ones((S,S)); a3[(V<0.03)&(rng.random((S,S))<0.5)]=0
Image.fromarray(np.dstack([c3.clip(0,1)*255,a3*255]).astype('uint8'),'RGBA').save('thobe_tex.png')
