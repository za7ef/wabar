# ---------------- عظام سلاسل القماش
import math
def smooth(a,b,x):
    t=max(0.0,min(1.0,(x-a)/(b-a))); return t*t*(3-2*t)
bpy.context.view_layer.objects.active=arm
for o in bpy.context.selected_objects: o.select_set(False)
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
eb=arm.data.edit_bones
inv=arm.matrix_world.inverted()
chains=[]  # (obj, name prefix, list of (u_center), z levels, parent, frac fn, maxfrac)
def ring_point(ob,u,z):
    # أقرب رأس في القطعة للزاوية u والارتفاع z
    th=2*math.pi*u
    best=None;bd=9
    for v in ob.data.vertices:
        p=ob.matrix_world@v.co
        a=math.atan2(p.x-AX.x,-(p.y-AX.y))%(2*math.pi)
        dd=min(abs(a-th),2*math.pi-abs(a-th))*0.3+abs(p.z-z)
        if dd<bd: bd=dd;best=p
    return best
specs=[]
# المشلح: 12 عمود حول (ما عدا الفتحة) × 3 عظام
for k in range(12):
    u=GAP/(2*math.pi)+(1-2*GAP/(2*math.pi))*(k+0.5)/12
    specs.append(('Mishlah','clM%02d'%k,u,[1.30,0.95,0.55,0.15],'Spine01'))
for k in range(10):
    specs.append(('ThobeHem','clT%02d'%k,(k+0.5)/10,[0.58,0.35,0.12],'Hips'))
for k in range(5):
    u=0.5+(k-2)*0.07
    specs.append(('Shmagh','clS%02d'%k,u,[1.47,1.33,1.18],'neck'))
objs={'Mishlah':mish,'ThobeHem':skirt,'Shmagh':shm}
bone_info=[]
for obn,pre,u,zs,par in specs:
    ob=objs[obn]; prev=eb[par]
    pts=[ring_point(ob,u,z) for z in zs]
    for s in range(len(zs)-1):
        b=eb.new('%s_%d'%(pre,s)); b.head=inv@pts[s]; b.tail=inv@pts[s+1]; b.parent=prev; b.use_connect=(s>0); prev=b
        bone_info.append((obn,b.name,u,zs[s],zs[s+1]))
bpy.ops.object.mode_set(mode='OBJECT')
# الأوزان: عمودين متجاورين × قطعة الارتفاع، مخلوطة مع الأوزان المنسوخة
import collections
for obn,ob in objs.items():
    bl=[x for x in bone_info if x[0]==obn]
    cols=sorted(set(x[2] for x in bl)); full=(obn=='ThobeHem')
    for x in bl:
        if x[1] not in ob.vertex_groups: ob.vertex_groups.new(name=x[1])
    for v in ob.data.vertices:
        p=ob.matrix_world@v.co
        a=(math.atan2(p.x-AX.x,-(p.y-AX.y))%(2*math.pi))/(2*math.pi)
        if obn=='Mishlah': fr=0.75*smooth(1.33,1.0,p.z)
        elif obn=='ThobeHem': fr=0.55*smooth(0.56,0.40,p.z)
        else: fr=smooth(1.52,1.38,p.z)*max(0.0,1-abs(a-0.5)/0.2)
        if fr<=0.001: continue
        # الأعمدة
        if full:
            n=len(cols); x=a*n-0.5; k0=int(math.floor(x))%n; k1=(k0+1)%n; t=x-math.floor(x)
            cw={cols[k0]:1-t,cols[k1]:t}
        else:
            if a<=cols[0]: cw={cols[0]:1.0}
            elif a>=cols[-1]: cw={cols[-1]:1.0}
            else:
                for i in range(len(cols)-1):
                    if cols[i]<=a<=cols[i+1]:
                        t=(a-cols[i])/(cols[i+1]-cols[i]); cw={cols[i]:1-t,cols[i+1]:t}
        # قطع الارتفاع
        w={}
        for (o_,bn,u,za,zb) in bl:
            if u not in cw: continue
            mid=(za+zb)/2; half=abs(za-zb)/2
            if p.z>max(za,zb)+0.02 and za!=max(x[3] for x in bl): continue
            hat=max(0.0,1-abs(p.z-mid)/(half*2))
            if hat>0: w[bn]=w.get(bn,0)+hat*cw[u]
        sw=sum(w.values())
        if sw<=0: continue
        for g in v.groups: g.weight*=(1-fr)
        for bn,ww in w.items(): ob.vertex_groups[bn].add([v.index],fr*ww/sw,'ADD')
print('BONES',len(bone_info))
