# sacar.py: brazos en T (los movimientos del juego lo suponen), materiales y .glb
import sys,os; sys.path.insert(0,'/home/claude/paine-quest/tools/cinematics'); sys.path.insert(0,'/home/user/work/obrero')
from blender_lib import *
from tpose import tpose
from PIL import Image
D='/home/user/work/obrero/'; OUT=sys.argv[1]; TC,TN,TR=[int(v) for v in sys.argv[2].split(',')]; CC,CN,CR=[int(v) for v in sys.argv[3].split(',')]
bpy.ops.wm.open_mainfile(filepath=D+'base.blend'); o=bpy.data.objects['Cuerpo']; ho=bpy.data.objects['Pelo']; a=[x for x in bpy.data.objects if x.type=='ARMATURE'][0]
for i,(n,t) in enumerate((('cuerpo',(TC,TN,TR)),('cabeza',(CC,CN,CR)))):
    p={}
    for k,s in zip(('color','normal','rug'),t): p[k]=D+'sal/%s_%s.png'%(n,k); Image.open(D+'%s_%s.png'%(n,k)).resize((s,s),Image.LANCZOS).save(p[k])
    m=bpy.data.materials.new('infectado_'+n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links
    def im(k,c): q=nt.nodes.new('ShaderNodeTexImage'); q.image=bpy.data.images.load(p[k]); q.image.name='%s_%s'%(n,k); q.image.colorspace_settings.name=c; return q
    L.new(im('color','sRGB').outputs[0],b.inputs['Base Color']); nm=nt.nodes.new('ShaderNodeNormalMap'); L.new(im('normal','Non-Color').outputs[0],nm.inputs['Color']); L.new(nm.outputs[0],b.inputs['Normal'])
    sp=nt.nodes.new('ShaderNodeSeparateColor'); L.new(im('rug','Non-Color').outputs[0],sp.inputs[0]); L.new(sp.outputs[1],b.inputs['Roughness']); L.new(sp.outputs[2],b.inputs['Metallic']); m.use_backface_culling=True
    o.material_slots[i].material=m
m=bpy.data.materials.new('infectado_pelo'); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; Image.open(D+'pelo.png').save(D+'sal/pelo.png'); q=nt.nodes.new('ShaderNodeTexImage'); q.image=bpy.data.images.load(D+'sal/pelo.png'); q.image.name='pelo'
b.inputs['Roughness'].default_value=.8; nt.links.new(q.outputs[0],b.inputs['Base Color']); mt=nt.nodes.new('ShaderNodeMath'); mt.operation='GREATER_THAN'; mt.inputs[1].default_value=.32; nt.links.new(q.outputs[1],mt.inputs[0]); nt.links.new(mt.outputs[0],b.inputs['Alpha']); m.use_backface_culling=False; ho.material_slots[0].material=m
if os.environ.get('MECHONES'): bpy.ops.object.select_all(action='DESELECT'); ho.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.join()
else: bpy.data.objects.remove(ho)
tpose(a,[o]); a.name='Obrero'; o.name='ObreroCuerpo'; o.parent=a
bpy.ops.object.select_all(action='DESELECT'); a.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active=a
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_image_format='JPEG',export_jpeg_quality=92,export_tangents=False,export_morph=False)
print('TAM',os.path.getsize(OUT),'TRIS',sum(len(p.vertices)-2 for p in o.data.polygons))
