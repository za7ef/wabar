vin=np.zeros(len(me.vertices),int); vout=np.zeros(len(me.vertices),int)
for i,f in enumerate(me.polygons):
    for v in f.vertices:
        if cls[i]==1 or (cls[i]==2 and (body.matrix_world@me.vertices[v].co).z<1.45): vin[v]+=1
        else: vout[v]+=1
bones=[(arm.matrix_world@b.head_local,arm.matrix_world@b.tail_local) for b in arm.data.bones]
def segd(p,a,b):
    ab=b-a; t=max(0,min(1,(p-a).dot(ab)/max(ab.length_squared,1e-9))); q=a+ab*t; return (p-q).length,q
for v in me.vertices:
    if vin[v.index]>0:
        p=body.matrix_world@v.co
        d,q=min((segd(p,a,b) for a,b in bones),key=lambda x:x[0])
        lim=0.08 if p.z>0.8 else 0.13
        if d>lim: v.co=body.matrix_world.inverted()@(q+(p-q)*(lim/d))
# الثوب القديم تحت الطرف الجديد: ننحّفه حول عظام الرجلين عشان ما يطلع من تحت التنورة
legb=[(arm.matrix_world@b.head_local,arm.matrix_world@b.tail_local) for b in arm.data.bones if b.name.endswith('UpLeg') or b.name.endswith('Leg')]
for v in me.vertices:
    p=body.matrix_world@v.co
    if 0.16<p.z<0.62:
        d,q=min((segd(p,a,b) for a,b in legb),key=lambda x:x[0])
        if d>0.075: v.co=body.matrix_world.inverted()@(q+(p-q)*(0.075/d))
