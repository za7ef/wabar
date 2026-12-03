from PIL import Image
import numpy as np, sys
def load(f, white_kill=True):
    a=np.array(Image.open(f).convert('RGBA')).astype(np.int32)
    if white_kill:
        rgb=a[...,:3]; near=(rgb.min(axis=2)>225)
        a[near,3]=0
    # kill long horizontal lines
    op=a[...,3]>40
    W=op.shape[1]
    for y in range(op.shape[0]):
        r=op[y]; best=cur=0
        for v in r:
            cur=cur+1 if v else 0; best=max(best,cur)
        if best>0.5*W: a[y,:,3]=0
    return a
def split(a,n):
    cols=np.where((a[...,3]>40).sum(axis=0)>2)[0]
    x0,x1=cols.min(),cols.max()+1; w=(x1-x0)/n
    return [(int(x0+k*w),int(x0+(k+1)*w)) for k in range(n)]
def frames(f,n,out,H, keep=None, white=True):
    a=load(f,white); segs=split(a,n)
    rows=np.where((a[...,3]>40).sum(axis=1)>2)[0]
    top,bot=rows.min(),rows.max()+1
    res=[]
    for i,(x0,x1) in enumerate(segs):
        if keep and i not in keep: continue
        sub=a[top:bot,x0:x1]
        res.append(Image.fromarray(sub.astype(np.uint8),'RGBA'))
    # common canvas: widest
    W=max(r.width for r in res); Hh=bot-top
    for i,r in enumerate(res):
        c=Image.new('RGBA',(W,Hh));c.paste(r,((W-r.width)//2,0))
        s=H/Hh; c=c.resize((max(1,int(W*s)),H),Image.LANCZOS)
        c.save(f'{out}_{i}.png'); print(out,i,c.size)
frames('walk.png',6,'../sprites/hero_walk',256)
frames('idle_aim.png',4,'../sprites/hero_pose',256)
frames('ghoul.png',4,'../sprites/ghoul',240)
frames('items.png',4,'../sprites/item',96)
