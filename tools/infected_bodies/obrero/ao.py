# ao.py: sombra de contacto horneada (1024) y puntos del esqueleto
import sys; sys.path.insert(0,'/home/claude/paine-quest/tools/cinematics')
from blender_lib import *
import numpy as np
bpy.ops.wm.open_mainfile(filepath='/home/user/work/obrero/base.blend')
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=24; s.cycles.device='CPU'
o=bpy.data.objects['Cuerpo']; bpy.data.objects['Pelo'].hide_render=True; a=[x for x in bpy.data.objects if x.type=='ARMATURE'][0]
np.savez('huesos.npz',**{b.name:np.array([b.head_local[:],b.tail_local[:]]) for b in a.data.bones})
if s.world is None: s.world=bpy.data.worlds.new('w')
s.world.light_settings.distance=.35
for sl,n in zip(o.material_slots,('cuerpo','cabeza')):
    nt=sl.material.node_tree; im=bpy.data.images.new('ao_'+n,1024,1024); t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; t.select=True
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
bpy.ops.object.bake(type='AO',margin=8,use_clear=True)
for n in ('cuerpo','cabeza'):
    im=bpy.data.images['ao_'+n]; im.filepath_raw='/home/user/work/obrero/ao_%s.png'%n; im.file_format='PNG'; im.save()
