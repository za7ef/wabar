import bpy, bmesh, numpy as np, json
from mathutils import Vector
from mathutils.kdtree import KDTree
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/tmp/quest/agent/hero/walk_najdi_f.glb')
body=[o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('Mesh')][0]
for o in list(bpy.data.objects):
    if o.type=='MESH' and o!=body: bpy.data.objects.remove(o)
before=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath='/tmp/quest/agent/hero/seg2.glb')
parts=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
def bb(pts):
    a=np.array(pts);return a.min(0),a.max(0)
bw=[body.matrix_world@v.co for v in body.data.vertices]; bmin,bmax=bb(bw)
allp=[o.matrix_world@v.co for o in parts for v in o.data.vertices]; pmin,pmax=bb(allp)
print('body',bmin,bmax,'parts',pmin,pmax)
kd=KDTree(len(allp)); lab=[]
i=0
for o in parts:
    idx=int(o.name.split('_')[-1].split('.')[0]) if o.name.startswith('tripo') else -1
    for v in o.data.vertices:
        p=(np.array(o.matrix_world@v.co)-pmin)/(pmax-pmin)*(bmax-bmin)+bmin
        kd.insert(Vector(p),i); lab.append(idx); i+=1
kd.balance()
print('names',[o.name for o in parts])
img=[n.image for n in body.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE'][0]
W,H=img.size; px=np.array(img.pixels[:]).reshape(H,W,4)
me=body.data; uv=me.uv_layers.active.data
res=[]
for f in me.polygons:
    c=body.matrix_world@f.center
    _,j,d=kd.find(c)
    u=np.mean([uv[l].uv for l in f.loop_indices],0)
    col=px[min(H-1,int(u[1]*H)),min(W-1,int(u[0]*W)),:3]
    lum=float(col@[0.3,0.59,0.11])
    res.append([lab[j],round(d,4),round(lum,3),round(c.z,3),round(c.x,3),round(c.y,3)])
json.dump(res,open('facelab.json','w'))
from collections import Counter
print(Counter(r[0] for r in res))
for k in range(12):
    L=[r[2] for r in res if r[0]==k]
    if L: print(k,len(L),'lum',round(np.median(L),3),'z',round(np.median([r[3] for r in res if r[0]==k]),2))
