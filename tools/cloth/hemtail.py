# طرف الثوب/المشلح: عظام سلاسل على المجسّم الواحد + ذيل شماغ صغير منفصل بعظام
import bpy, math, numpy as np
from mathutils import Vector
SRC='/tmp/quest/agent/wabar/game/hero3d/walk.glb'; OUT='/tmp/quest/agent/c2/hero_hemtail.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
body=bpy.data.objects['Mesh_0']
W=arm.matrix_world
def bh(n): return W@arm.data.bones[n].head_local
AX=bh('Hips'); HEAD=bh('Head')
fwd=(bh('headfront')-HEAD); fwd.z=0; fwd.normalize()
side=Vector((fwd.y,-fwd.x,0))
def sm(a,b,x):
    t=max(0.0,min(1.0,(x-a)/(b-a))); return t*t*(3-2*t)
dg=bpy.context.evaluated_depsgraph_get()
V=np.array([tuple(body.matrix_world@v.co) for v in body.data.vertices])
def ang(p):  # 0 = قدّام
    d=Vector((p[0]-AX.x,p[1]-AX.y,0))
    return math.atan2(d.dot(side),d.dot(fwd))%(2*math.pi)
A=np.array([ang(p) for p in V]); R=np.hypot(V[:,0]-AX.x,V[:,1]-AX.y)
# ---------- عظام الطرف
def ring(u,z):
    th=2*math.pi*u
    da=np.minimum(abs(A-th),2*math.pi-abs(A-th))
    m=(da<0.18)&(abs(V[:,2]-z)<0.03)
    i=np.where(m)[0]; j=i[np.argmax(R[i])]
    p=Vector(V[j]); d=Vector((p.x-AX.x,p.y-AX.y,0)).normalized()
    return p-d*0.02   # جوّا السطح شوي
NC=10; ZS=[0.54,0.34,0.13]
bpy.context.view_layer.objects.active=arm; arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT'); eb=arm.data.edit_bones; inv=W.inverted()
cols=[]
for k in range(NC):
    u=(k+0.5)/NC; pts=[ring(u,z) for z in ZS]; prev=eb['Hips']; names=[]
    for s in range(2):
        b=eb.new('clT%02d_%d'%(k,s)); b.head=inv@pts[s]; b.tail=inv@pts[s+1]; b.parent=prev; b.use_connect=(s>0); prev=b; names.append(b.name)
    cols.append((u,names))
# ---------- ذيل الشماغ: خط الوسط خلف الراس
back=-fwd
def backpt(z):
    lat=np.array([Vector((p[0]-HEAD.x,p[1]-HEAD.y,0)).dot(side) for p in V])
    m=(abs(lat)<0.035)&(abs(V[:,2]-z)<0.015)
    i=np.where(m)[0]
    dd=[Vector((V[j][0]-HEAD.x,V[j][1]-HEAD.y,0)).dot(back) for j in i]
    p=Vector(V[i[int(np.argmax(dd))]]); return p+back*0.022
TZ=[1.555,1.49,1.42,1.35,1.28,1.21]
cen=[backpt(z) for z in TZ]
tb=[]; prev=eb['Head']
for s,(a,b2) in enumerate([(0,2),(2,4),(4,5)]):
    b=eb.new('clS00_%d'%s); b.head=inv@cen[a]; b.tail=inv@cen[b2]; b.parent=prev; b.use_connect=(s>0); prev=b; tb.append(b.name)
bpy.ops.object.mode_set(mode='OBJECT')
# ---------- أوزان الطرف على المجسّم
for u,ns in cols:
    for n in ns: body.vertex_groups.new(name=n)
feet=[bh('LeftFoot'),bh('RightFoot'),bh('LeftToeBase') if 'LeftToeBase' in arm.data.bones else bh('LeftFoot'),bh('RightToeBase') if 'RightToeBase' in arm.data.bones else bh('RightFoot')]
for vi,v in enumerate(body.data.vertices):
    p=Vector(V[vi]); z=p.z
    fr=sm(0.54,0.36,z)*sm(0.09,0.16,z)
    if fr<=0: continue
    df=min((p-f).length for f in feet); fr*=sm(0.07,0.12,df)
    a=A[vi]; front=max(0.0,math.cos(a))   # قدّام: أقل عشان الرجلين
    fr*=0.92-0.35*front
    if fr<=0.005: continue
    x=a/(2*math.pi)*NC-0.5; k0=int(math.floor(x))%NC; k1=(k0+1)%NC; t=x-math.floor(x)
    w={}
    for kk,cw in ((k0,1-t),(k1,t)):
        n0,n1=cols[kk][1]
        # العظمة الأولى للنص الفوقاني والثانية للتحت
        q=sm(0.40,0.28,z)
        w[n0]=w.get(n0,0)+cw*(1-q); w[n1]=w.get(n1,0)+cw*q
    for g in v.groups: g.weight*=(1-fr)
    for n,ww in w.items():
        if ww>0: body.vertex_groups[n].add([vi],fr*ww,'ADD')
# ---------- مجسّم الذيل
img=bpy.data.images['Image_0']; iw,ih=img.size; px=np.array(img.pixels[:]).reshape(ih,iw,4)
uvl=body.data.uv_layers.active.data; cs=[]
for poly in body.data.polygons:
    for li in poly.loop_indices:
        vi=body.data.loops[li].vertex_index; p=V[vi]
        if p[2]>1.36 and p[2]<1.56 and Vector((p[0]-HEAD.x,p[1]-HEAD.y,0)).dot(back)>0.04:
            uv=uvl[li].uv; c=px[min(ih-1,int(uv.y*ih)),min(iw-1,int(uv.x*iw))][:3]
            if c.mean()>0.35: cs.append(c)
col=np.median(np.array(cs),axis=0); print('SHMAGH_COL',col,len(cs))
TW,TH=64,128; rng=np.random.default_rng(3); tex=np.zeros((TH,TW,4))
yy,xx=np.mgrid[0:TH,0:TW]
shade=1+0.06*np.sin(xx/TW*math.pi*5+rng.random())-0.08*(1-yy/TH)+rng.normal(0,0.03,(TH,TW))
tex[...,:3]=np.clip(col[None,None,:]*shade[...,None],0,1)
fr_=(yy<10)&((xx%5)<3); tex[...,3]=1.0; tex[(yy<5)&~fr_,3]=0.0   # طرف منسّل تحت (V=0 تحت)
timg=bpy.data.images.new('ShmaghTail_tex',TW,TH,alpha=True); timg.pixels=tex.ravel().tolist()
timg.filepath_raw='/tmp/quest/agent/c2/shmagh_tail.png'; timg.file_format='PNG'; timg.save(); timg.pack()
verts=[];faces=[];uvs=[]
NX=4
for r,z in enumerate(TZ):
    c=cen[r]; wd=0.07+0.035*r/(len(TZ)-1)
    for i in range(NX+1):
        s=-1+2*i/NX
        p=c+side*s*wd - back*0.012*(s*s)   # يلتف حول الراس شوي
        verts.append(p); uvs.append((i/NX,1-r/(len(TZ)-1)))
for r in range(len(TZ)-1):
    for i in range(NX):
        a=r*(NX+1)+i; faces.append((a,a+1,a+NX+2,a+NX+1))
me=bpy.data.meshes.new('ShmaghTail'); me.from_pydata([tuple(v) for v in verts],[],faces); me.update()
uvL=me.uv_layers.new()
for poly in me.polygons:
    for li in poly.loop_indices: uvL.data[li].uv=uvs[me.loops[li].vertex_index]
ob=bpy.data.objects.new('ShmaghTail',me); bpy.context.scene.collection.objects.link(ob)
# الوجه للخلف
for poly in me.polygons:
    if poly.normal.dot(back)<0: poly.flip()
mat=bpy.data.materials.new('ShmaghTail'); mat.use_nodes=True; nt=mat.node_tree
bs=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=timg
nt.links.new(ti.outputs['Color'],bs.inputs['Base Color']); nt.links.new(ti.outputs['Alpha'],bs.inputs['Alpha'])
mat.blend_method='CLIP'; me.materials.append(mat)
ob.parent=arm
mod=ob.modifiers.new('Armature','ARMATURE'); mod.object=arm
gH=ob.vertex_groups.new(name='Head'); g=[ob.vertex_groups.new(name=n) for n in tb]
segs=[(0,2),(2,4),(4,5)]
for vi in range(len(verts)):
    r=vi//(NX+1)
    if r==0: gH.add([vi],1.0,'REPLACE'); continue
    for s,(a,b2) in enumerate(segs):
        if a<r<=b2:
            t=(r-a)/(b2-a); g[s].add([vi],1.0-0.5*(1-t) if s>0 else 1.0,'REPLACE')
            if s>0: g[s-1].add([vi],0.5*(1-t),'REPLACE')
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_animations=True,export_skins=True,export_apply=False,export_yup=True)
print('DONE',len(cols),len(verts))
