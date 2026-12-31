# ref.py: guarda la pose de reposo de cada hueso del obrero; todos los demás se pintan en su espacio
import bpy,numpy as np
bpy.ops.wm.open_mainfile(filepath='/home/user/work/obrero/base.blend'); a=[x for x in bpy.data.objects if x.type=='ARMATURE'][0]
np.savez('/home/user/work/inf/ref.npz',**{b.name:np.array(b.matrix_local) for b in a.data.bones})
