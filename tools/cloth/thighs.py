# تنعيم أوزان مقدمة الثوب عند الفخذين: جزء من وزن الفخذ ينتقل للورك، والفخذين يتقاسمون الباقي
import bpy, math
from mathutils import Vector
SRC='/tmp/quest/agent/wabar/game/hero3d/walk.glb'; OUT='/tmp/quest/agent/c2/hero_thighs.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; body=bpy.data.objects['Mesh_0']; W=arm.matrix_world
def bh(n): return W@arm.data.bones[n].head_local
AX=bh('Hips'); fwd=bh('headfront')-bh('Head'); fwd.z=0; fwd.normalize()
def sm(a,b,x):
    t=max(0.0,min(1.0,(x-a)/(b-a))); return t*t*(3-2*t)
G={g.name:g.index for g in body.vertex_groups}
print([n for n in G if 'Leg' in n or 'Hip' in n])
H=G['Hips']; LS=[G['LeftUpLeg'],G['LeftLeg']]; RS=[G['RightUpLeg'],G['RightLeg']]
n=0
for v in body.data.vertices:
    p=body.matrix_world@v.co; z=p.z
    a=sm(0.20,0.34,z)*sm(1.02,0.86,z)          # من فوق القدم لين الورك
    if a<=0: continue
    d=Vector((p.x-AX.x,p.y-AX.y,0)); f=d.normalized().dot(fwd) if d.length>1e-4 else 0
    a*=0.2+0.45*sm(-0.2,0.6,f)                # المقدمة أكثر (لين ٦٥٪)
    w={g.group:g.weight for g in v.groups}
    tot=sum(w.get(i,0) for i in LS+RS)
    if tot<0.02: continue
    mv=tot*a*0.5; share=tot*a*0.5             # نص للورك، ونص يتوزع بالتساوي على الرجلين
    for side in (LS,RS):
        st=sum(w.get(i,0) for i in side)
        for i in side:
            frac=(w.get(i,0)/st) if st>1e-6 else 0.5
            body.vertex_groups[i].add([v.index],w.get(i,0)*(1-a)+share/2*frac,'REPLACE')
    body.vertex_groups[H].add([v.index],w.get(H,0)+mv,'REPLACE'); n+=1
print('CHANGED',n)
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_animations=True,export_skins=True,export_yup=True)
print('DONE')
