import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0])
from blender_lib import *
from PIL import Image
import numpy as np, os
O='/home/user/cine/salinas/'; os.makedirs(O,exist_ok=True)
def tex(src,dst,size,tint=None,q=92,mouth=False):
    im=Image.open(src).convert('RGB').resize((size,size),Image.LANCZOS)
    if tint is not None:
        lin=(np.asarray(im)/255.)**2.2*np.array(tint); im=Image.fromarray((np.clip(lin,0,1)**(1/2.2)*255).astype('u1'))
    if mouth:   # el interior de la boca va oscuro: con la luz fría de la noche los dientes se veían azules
        a=np.asarray(im).astype(float); a[int(size*.6):,:int(size*.197)]*=(.40,.30,.24); im=Image.fromarray(a.astype('u1'))
    im.save(dst,quality=q)
tex('/home/user/work/uni_body.png',O+'salinas_body.jpg',1024,(.72,.72,.70)); tex('/home/user/work/uni_head.png',O+'salinas_head.jpg',1024,(.9,.86,.82),mouth=True)
tex(R+'sm022_body_normal.tga',O+'salinas_body_n.jpg',1024); tex(R+'sm022_head_normal.tga',O+'salinas_head_n.jpg',512)
reset()
a,m=avatar('Military_Male_05',{'body':mat('salinas_body',O+'salinas_body.jpg',normal=O+'salinas_body_n.jpg',rough=.9),'head':mat('salinas_head',O+'salinas_head.jpg',normal=O+'salinas_head_n.jpg',rough=.62)})
a.name='Salinas'; bpy.context.view_layer.update()
for o in list(bpy.data.objects):
    if o not in [a]+m: bpy.data.objects.remove(o,do_unlink=True)
for o in m:
    mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
bpy.ops.object.select_all(action='DESELECT')
for o in [a]+m: o.select_set(True)
bpy.context.view_layer.objects.active=a
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for o in m:
    o.parent=a; o.name='SalinasBody'
    for md in o.modifiers: print(md.type,md.object)
bpy.ops.export_scene.gltf(filepath=O+'salinas.glb',export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_image_format='JPEG',export_jpeg_quality=90,export_tangents=False)
print(os.path.getsize(O+'salinas.glb'))
