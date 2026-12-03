import bpy, bmesh, numpy as np, json
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/tmp/quest/agent/hero/walk_najdi_f.glb')
body=[o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Mesh')][0]
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type=='MESH' and o!=body: bpy.data.objects.remove(o)
res=json.load(open('facelab.json'))
me=body.data
N=len(me.polygons)
cls=np.zeros(N,int)  # 0 body,1 mishlah,2 shmagh
for i,r in enumerate(res):
    l,d,lum,z=r[0],r[1],r[2],r[3]
    if l in (0,3,5) or (l==1 and lum<0.2): cls[i]=1
    if l==2 and z<1.66: cls[i]=2
    x=r[4]
    sash=0.88<z<1.10 and abs(x)<0.22
    if cls[i]==0 and lum<0.24 and 0.10<z<1.42 and not sash and l not in (8,9,11): cls[i]=1
# جيران الأوجه
bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
nb=[[g.index for e in f.edges for g in e.link_faces if g.index!=f.index] for f in bm.faces]
for it in range(6):
    new=cls.copy()
    for i in range(N):
        if not nb[i]: continue
        c=np.bincount([cls[j] for j in nb[i]]+[cls[i]],minlength=3)
        if c.max()>=3 and c.argmax()!=cls[i]: new[i]=c.argmax()
    cls=new
# أزل الجزر الصغيرة (أقل من 40 وجه) وخلّها جسم
seen=np.zeros(N,bool)
for i in range(N):
    if seen[i] or cls[i]==0: continue
    st=[i];comp=[];seen[i]=True
    while st:
        a=st.pop();comp.append(a)
        for b in nb[a]:
            if not seen[b] and cls[b]==cls[i]: seen[b]=True;st.append(b)
    if len(comp)<25:
        for a in comp: cls[a]=0
print('counts',np.bincount(cls))
np.save('cls.npy',cls)

# ---------- 1) الجسم: نلوّن مكان المشلح والشماغ المطبوعين بلون الثوب، ونشد المشلح للداخل
img=[n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]
W,H=img.size; px=np.array(img.pixels[:]).reshape(H,W,4).copy()
orig=px.copy()
uvl=me.uv_layers.active.data
# لون الثوب: وسيط الأوجه الفاتحة تحت الخصر غير المشلح
thobe=[]
for i,r in enumerate(res):
    if cls[i]==0 and r[0]==1 and r[2]>0.3: thobe.append(i)
tc=[]
for i in thobe[::7]:
    u=np.mean([uvl[l].uv for l in me.polygons[i].loop_indices],0)
    tc.append(orig[int(u[1]*H)%H,int(u[0]*W)%W,:3])
tcol=np.median(tc,0); print('thobe col',tcol)
mask=np.zeros((H,W),bool)
def rast(tri):
    p=np.array(tri)*[W,H]
    x0,y0=np.floor(p.min(0)).astype(int); x1,y1=np.ceil(p.max(0)).astype(int)
    x0=max(x0-1,0);y0=max(y0-1,0);x1=min(x1+1,W-1);y1=min(y1+1,H-1)
    if x1<x0 or y1<y0: return
    xs,ys=np.meshgrid(np.arange(x0,x1+1)+0.5,np.arange(y0,y1+1)+0.5)
    a,b,c=p
    def ed(p0,p1): return (p1[0]-p0[0])*(ys-p0[1])-(p1[1]-p0[1])*(xs-p0[0])
    e0,e1,e2=ed(a,b),ed(b,c),ed(c,a)
    m=((e0>=-2)&(e1>=-2)&(e2>=-2))|((e0<=2)&(e1<=2)&(e2<=2))
    mask[y0:y1+1,x0:x1+1]|=m
for i in range(N):
    if cls[i]==0: continue
    ls=me.polygons[i].loop_indices
    t=[uvl[l].uv[:] for l in ls]
    for k in range(1,len(t)-1): rast([t[0],t[k],t[k+1]])
rng=np.random.default_rng(1)
noise=rng.normal(0,0.025,(H,W,1))
px[mask,:3]=np.clip(tcol+noise[mask]*1.0,0,1)
bimg=bpy.data.images.new('body_tex',W,H); bimg.pixels[:]=px.ravel(); bimg.filepath_raw='/tmp/quest/agent/cloth/body_tex.png'; bimg.file_format='PNG'; bimg.save()
# ---------- 2) الأغطية الجديدة: نسخة من أوجه المشلح والشماغ، منفوخة للخارج شوي
def make_piece(k,name,off,texfile):
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True); bpy.context.view_layer.objects.active=body
    bpy.ops.object.duplicate()
    ob=bpy.context.active_object; ob.name=name; ob.data.name=name
    b2=bmesh.new(); b2.from_mesh(ob.data); b2.faces.ensure_lookup_table()
    bmesh.ops.delete(b2,geom=[f for f in b2.faces if cls[f.index]!=k],context='FACES')
    b2.normal_update()
    for v in b2.verts: v.co+=v.normal*off
    b2.to_mesh(ob.data); b2.free()
    # خامة خاصة
    mat=bpy.data.materials.new(name+'_mat'); mat.use_nodes=True
    t=mat.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(texfile)
    mat.node_tree.links.new(t.outputs[0],mat.node_tree.nodes['Principled BSDF'].inputs[0])
    ob.data.materials.clear(); ob.data.materials.append(mat)
    return ob
oimg=bpy.data.images.new('cloth_tex',W,H); oimg.pixels[:]=orig.ravel(); oimg.filepath_raw='/tmp/quest/agent/cloth/cloth_tex.png'; oimg.file_format='PNG'; oimg.save()
mish=make_piece(1,'Mishlah',0.012,'/tmp/quest/agent/cloth/cloth_tex.png')
shm=make_piece(2,'Shmagh',0.008,'/tmp/quest/agent/cloth/cloth_tex.png')
# الجسم: خامة جديدة + نشد مكان المشلح للداخل (نحو العظم الأقرب)
t=[n for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]; t.image=bpy.data.images.load('/tmp/quest/agent/cloth/body_tex.png')
vin=np.zeros(len(me.vertices),int); vout=np.zeros(len(me.vertices),int)
for i,f in enumerate(me.polygons):
    for v in f.vertices:
        if cls[i]==1: vin[v]+=1
        else: vout[v]+=1
bones=[(arm.matrix_world@b.head_local,arm.matrix_world@b.tail_local) for b in arm.data.bones]
def segd(p,a,b):
    ab=b-a; t=max(0,min(1,(p-a).dot(ab)/max(ab.length_squared,1e-9))); q=a+ab*t; return (p-q).length,q
moved=0
for v in me.vertices:
    if vin[v.index]>0 and vout[v.index]==0:
        p=body.matrix_world@v.co
        d,q=min((segd(p,a,b) for a,b in bones),key=lambda x:x[0])
        lim=0.11 if p.z>0.8 else 0.16
        if d>lim:
            v.co=body.matrix_world.inverted()@(q+(p-q)*(lim/d)); moved+=1
print('shrunk verts',moved)
bpy.ops.export_scene.gltf(filepath='/tmp/quest/agent/cloth/pieces.glb',export_format='GLB',export_animations=True)
