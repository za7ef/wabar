import bpy, bmesh, numpy as np, math, json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
rng=np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/tmp/quest/agent/hero/walk_najdi_f.glb')
body=[o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Mesh')][0]
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type=='MESH' and o!=body: bpy.data.objects.remove(o)
# نسخة أصلية للمرجع (أوزان + شكل)
src=body.copy(); src.data=body.data.copy(); src.name='SRC'; bpy.context.collection.objects.link(src)
bm=bmesh.new(); bm.from_mesh(body.data); bm.transform(body.matrix_world)
hg=[g.index for g in body.vertex_groups if 'Hand' in g.name]
hv=set(v.index for v in body.data.vertices if sum(x.weight for x in v.groups if x.group in hg)>0.3)
bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index in hv],context='VERTS')
bvh=BVHTree.FromBMesh(bm)
AX=Vector((0.0,-0.02,0.0))
def cast_in(p_out,target):
    d=(target-p_out); L=d.length; d.normalize()
    hit=bvh.ray_cast(p_out,d,L)
    return hit[0]
# ---------------- المشلح: صفيحة مفتوحة من قدّام
NT,NZ=120,70; GAP=math.radians(28)
z0,z1=0.15,1.38
verts=[];uvs=[];grid={}
hem_cut=rng.uniform(0,0.035,NT+1)
for j in range(NZ+1):
    v=j/NZ; z=z0+(z1-z0)*v
    for i in range(NT+1):
        u=i/NT
        th=GAP+(2*math.pi-2*GAP)*u          # 0 = قدّام (-Y)
        dirv=Vector((math.sin(th),-math.cos(th),0))
        c=Vector((AX.x,AX.y,z))
        hp=cast_in(c+dirv*1.2,c)
        r=(hp-c).length if hp else 0.2
        r=max(r,0.13)
        p=c+dirv*(r+0.03)
        if j==0: p.z-=hem_cut[i]
        grid[(i,j)]=len(verts); verts.append(p); uvs.append((u,v))
faces=[(grid[(i,j)],grid[(i+1,j)],grid[(i+1,j+1)],grid[(i,j+1)]) for j in range(NZ) for i in range(NT)]
def mkobj(name,verts,faces,uvs):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.update()
    uvl=me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        for li in p.loop_indices: uvl.data[li].uv=uvs[me.loops[li].vertex_index]
    ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob)
    # تنعيم بسيط
    md=ob.modifiers.new('sm','SMOOTH'); md.iterations=2; md.factor=0.4
    bpy.context.view_layer.objects.active=ob; bpy.ops.object.modifier_apply(modifier='sm')
    return ob
mish=mkobj('Mishlah',verts,faces,uvs)
bm2=bmesh.new(); bm2.from_mesh(body.data); bm2.transform(body.matrix_world)
bm3=bmesh.new(); bm3.from_mesh(mish.data); bm3.transform(mish.matrix_world)
bvh_b=bvh; bvh=BVHTree.FromBMesh(bm2); bvh_m=BVHTree.FromBMesh(bm3)
def cast_in(p_out,target):
    d=(target-p_out); L=d.length; d.normalize()
    h=[x[0] for x in (bvh.ray_cast(p_out,d,L),bvh_m.ray_cast(p_out,d,L)) if x[0]]
    return min(h,key=lambda q:(q-p_out).length) if h else None
# ---------------- الشماغ: غطاء من مستوى العقال لين الكتف، وذيل أطول ورا
C=Vector((0.0,-0.005,1.56))
NA,NE=96,40
verts=[];uvs=[];grid={}
for j in range(NE+1):
    v=j/NE
    for i in range(NA+1):
        u=i/NA; th=2*math.pi*u     # 0 = قدّام
        back=max(0.0,-math.cos(th))   # 1 ورا
        e_top=math.radians(38); e_bot=math.radians(-42-22*back)
        e=e_top+(e_bot-e_top)*v
        dirv=Vector((math.sin(th)*math.cos(e),-math.cos(th)*math.cos(e),math.sin(e)))
        hp=cast_in(C+dirv*0.9,C)
        r=(hp-C).length if hp else 0.12
        p=C+dirv*(r+0.025)
        if j==NE: p.z-=rng.uniform(0,0.02)
        grid[(i,j)]=len(verts); verts.append(p); uvs.append((u,v))
faces=[]
for j in range(NE):
    for i in range(NA):
        th=2*math.pi*(i+0.5)/NA; e=math.radians(38)+(math.radians(-55)-math.radians(38))*(j+0.5)/NE
        front=math.cos(th)>math.cos(math.radians(48))
        if front and -35<math.degrees(e)<40: continue    # الوجه مكشوف
        faces.append((grid[(i,j)],grid[(i+1,j)],grid[(i+1,j+1)],grid[(i,j+1)]))
shm=mkobj('Shmagh',verts,faces,uvs)
def setmat(ob,f):
    mat=bpy.data.materials.new(ob.name+'_mat'); mat.use_nodes=True; mat.blend_method='CLIP'
    t=mat.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load('/tmp/quest/agent/cloth/'+f)
    p=mat.node_tree.nodes['Principled BSDF']
    mat.node_tree.links.new(t.outputs[0],p.inputs['Base Color']); mat.node_tree.links.new(t.outputs[1],p.inputs['Alpha'])
    mat.use_backface_culling=False
    ob.data.materials.append(mat)
setmat(mish,'mishlah_tex.png'); setmat(shm,'shmagh_tex.png')
# ---------------- الجسم: نلوّن المشلح والشماغ المطبوعين بلون الثوب وننحّف المشلح
cls=np.load('cls.npy'); me=body.data; N=len(me.polygons)
img=[n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]
img2=bpy.data.images.load('/tmp/quest/agent/cloth/body_tex.png'); [n for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0].image=img2
exec(open('shrink.py').read())
# ---------------- طرف الثوب: تنورة واسعة كاملة الدوران
NT2,NZ2=96,30; z0s,z1s=0.12,0.58
verts=[];uvs=[];grid={}
for j in range(NZ2+1):
    v=j/NZ2; z=z0s+(z1s-z0s)*v
    for i in range(NT2+1):
        u=i/NT2; th=2*math.pi*u
        dirv=Vector((math.sin(th),-math.cos(th),0)); c=Vector((AX.x,AX.y,z))
        d_=(c-(c+dirv*1.2)).normalized(); h=bvh_b.ray_cast(c+dirv*1.2,d_,1.2)[0]
        r=max((h-c).length if h else 0.15,0.12)
        p=c+dirv*(r+0.012)
        if j==0: p.z-=rng.uniform(0,0.02)
        grid[(i,j)]=len(verts); verts.append(p); uvs.append((u,v))
faces=[(grid[(i,j)],grid[(i+1,j)],grid[(i+1,j+1)],grid[(i,j+1)]) for j in range(NZ2) for i in range(NT2)]
skirt=mkobj('ThobeHem',verts,faces,uvs)
setmat(skirt,'thobe_tex.png')
# الأوجه تطالع لبرا
for ob,cen in ((mish,None),(shm,C),(skirt,None)):
    me_=ob.data; flip=0
    for p in me_.polygons:
        cc=p.center; ax=Vector((AX.x,AX.y,cc.z)) if cen is None else cen
        if p.normal.dot(cc-ax)<0: flip+=1
    if flip>len(me_.polygons)/2: 
        for p in me_.polygons: p.flip()
    me_.update()
# ---------------- الأوزان: من النسخة الأصلية (نفس حركة المشلح المطبوع)
for ob in (mish,shm,skirt):
    for g in src.vertex_groups: ob.vertex_groups.new(name=g.name)
    dt=ob.modifiers.new('dt','DATA_TRANSFER'); dt.object=src; dt.use_vert_data=True
    dt.data_types_verts={'VGROUP_WEIGHTS'}; dt.vert_mapping='POLYINTERP_NEAREST'
    dt.layers_vgroup_select_src='ALL'; dt.layers_vgroup_select_dst='NAME'
    bpy.context.view_layer.objects.active=ob; bpy.ops.object.modifier_apply(modifier='dt')
    ob.parent=arm; ob.matrix_parent_inverse=arm.matrix_world.inverted()
    a=ob.modifiers.new('Armature','ARMATURE'); a.object=arm
bpy.data.objects.remove(src)
exec(open('bones.py').read())
bpy.ops.export_scene.gltf(filepath='/tmp/quest/agent/cloth/pieces2.glb',export_format='GLB',export_animations=True)
print('DONE',len(mish.data.vertices),len(shm.data.vertices))
