import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from blender_lib import *
import numpy as np
C=Quaternion((1,0,0),-math.pi/2)  # blender z-up -> y-up
av='Female_Adult_09' if sys.argv[1]=='f' else 'Military_Male_05'
reset(); a,m=avatar(av,{})
mw=a.matrix_world
names=[b.name for b in a.data.bones]
rest={b.name:(mw@b.matrix_local) for b in a.data.bones}
np.savez('/home/user/cine/rest_%s.npz'%sys.argv[1],names=names,parents=[names.index(b.parent.name) if b.parent else -1 for b in a.data.bones],
  pos=np.array([list(C.to_matrix()@rest[n].translation) for n in names]),
  rot=np.array([list(C@rest[n].to_quaternion()) for n in names]))
for f in sys.argv[2:]:
    arm=anim(f+'.max.fbx')
    acts=[arm.animation_data.action]+[b for b in bpy.data.actions]
    r=arm.animation_data.action.frame_range; F=range(int(r[0]),int(r[1])+1)
    q=np.zeros((len(F),len(names),4)); p=np.zeros((len(F),len(names),3)); q[...,0]=1
    idx=[(i,n,arm.pose.bones.get(n)) for i,n in enumerate(names)]
    miss=[n for i,n,b in idx if b is None]
    for k,fr in enumerate(F):
        bpy.context.scene.frame_set(fr)
        for i,n,b in idx:
            if b is None: continue
            M=arm.matrix_world@b.matrix
            q[k,i]=list(C@(M.to_quaternion()@rest[n].to_quaternion().inverted())@C.inverted()); p[k,i]=list(C.to_matrix()@M.translation)
    for k in range(1,len(F)):
        s=np.sign((q[k]*q[k-1]).sum(-1)); s[s==0]=1; q[k]*=s[:,None]
    np.savez_compressed('/home/user/cine/clips/%s.npz'%f,q=q.astype('f4'),p=p.astype('f4'))
    print('CLIP',f,len(F),miss[:4],'pelvis',p[0,0].round(3),p[-1,0].round(3),flush=True)
    for o in list(bpy.data.objects):
        if o not in [a]+m: bpy.data.objects.remove(o,do_unlink=True)
