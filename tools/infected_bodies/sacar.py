# sacar.py <tipo> <salida.glb>: brazos en T (los movimientos del juego lo suponen), materiales «infectado_*» y .glb
import sys,os; sys.path[:0]=['/home/claude/paine-quest/tools/cinematics','/home/user/work/inf']
from blender_lib import *
from tpose import tpose
from tipos import T as TT
from PIL import Image
t_,OUT=sys.argv[1:3]; C=TT[t_]; D='/home/user/work/inf/'+t_+'/'; os.makedirs(D+'sal',exist_ok=True); NOM=t_.capitalize()
bpy.ops.wm.open_mainfile(filepath=D+'base.blend'); o=bpy.data.objects['Cuerpo']; a=[x for x in bpy.data.objects if x.type=='ARMATURE'][0]
for i,sl in enumerate(o.material_slots):
    n={'body':'cuerpo','head':'cabeza','opac':'pelo','helm':'casco'}[sl.material.name.split('_')[1][:4]]; m=bpy.data.materials.new('infectado_'+n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links; tam=C.get('tam',{}).get(n,(1024,1024,512) if n!='casco' else (512,512,256))
    def im(k,s,c,ext='png'):
        p=D+'sal/%s_%s.%s'%(n,k,'png' if n=='pelo' else 'jpg'); Image.open(D+('%s_%s.png'%(n,k) if n!='pelo' else 'pelo.png')).resize((s,s),Image.LANCZOS).save(p,quality=93); q=nt.nodes.new('ShaderNodeTexImage'); q.image=bpy.data.images.load(p); q.image.name='%s_%s'%(n,k) if n!='pelo' else 'pelo'; q.image.colorspace_settings.name=c; return q
    if n=='pelo':
        q=im('color',C.get('tam_pelo',1024),'sRGB'); L.new(q.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.78; mt=nt.nodes.new('ShaderNodeMath'); mt.operation='GREATER_THAN'; mt.inputs[1].default_value=.38; L.new(q.outputs[1],mt.inputs[0]); L.new(mt.outputs[0],b.inputs['Alpha']); m.use_backface_culling=False
    else:
        L.new(im('color',tam[0],'sRGB').outputs[0],b.inputs['Base Color']); nm=nt.nodes.new('ShaderNodeNormalMap'); L.new(im('normal',tam[1],'Non-Color').outputs[0],nm.inputs['Color']); L.new(nm.outputs[0],b.inputs['Normal']); sp=nt.nodes.new('ShaderNodeSeparateColor'); L.new(im('rug',tam[2],'Non-Color').outputs[0],sp.inputs[0]); L.new(sp.outputs[1],b.inputs['Roughness']); L.new(sp.outputs[2],b.inputs['Metallic']); m.use_backface_culling=True
    sl.material=m
tpose(a,[o]); a.name=NOM; o.name=NOM+'Cuerpo'; o.parent=a
bpy.ops.object.select_all(action='DESELECT'); a.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active=a
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_image_format='AUTO',export_jpeg_quality=92,export_tangents=False,export_morph=False)
print('TAM',t_,os.path.getsize(OUT),'TRIS',sum(len(p.vertices)-2 for p in o.data.polygons))
