import bpy,math
from mathutils import Matrix,Vector,Quaternion,Euler
R='/home/user/work/rb/'
G='/home/claude/chrisalainibacache/paine-quest/'
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=48; s.cycles.use_denoising=True
    s.render.threads_mode='AUTO'; s.view_settings.view_transform='AgX'
    s.world=bpy.data.worlds.new('w'); s.world.use_nodes=True
    bg=s.world.node_tree.nodes.get('Background') or s.world.node_tree.nodes.new('ShaderNodeBackground')
    bg.inputs[0].default_value=(.05,.07,.12,1); bg.inputs[1].default_value=.25
def imp(f):
    b=set(bpy.data.objects); a=set(bpy.data.actions)
    if f.endswith('.fbx'): bpy.ops.import_scene.fbx(filepath=f)
    else: bpy.ops.import_scene.gltf(filepath=f)
    return [o for o in bpy.data.objects if o not in b],[x for x in bpy.data.actions if x not in a]
def mat(name,img=None,tint=None,col=(.5,.5,.5),rough=.8,metal=0,normal=None,alpha=False,scale=None,sat=1.0):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Base Color'].default_value=(*col,1)
    if img:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(img,check_existing=True); out=t.outputs[0]
        if scale:
            tc=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3
            nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],t.inputs[0]); t.projection='BOX'; t.projection_blend=.1
        if sat!=1.0:
            h=nt.nodes.new('ShaderNodeHueSaturation'); h.inputs['Saturation'].default_value=sat; nt.links.new(out,h.inputs['Color']); out=h.outputs[0]
        if tint:
            mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1
            nt.links.new(out,mx.inputs[6]); mx.inputs[7].default_value=(*tint,1); out=mx.outputs[2]
        nt.links.new(out,b.inputs['Base Color'])
        if alpha: nt.links.new(t.outputs[1],b.inputs['Alpha'])
    if normal:
        n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(normal,check_existing=True); n.image.colorspace_settings.name='Non-Color'
        nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(n.outputs[0],nm.inputs['Color']); nt.links.new(nm.outputs[0],b.inputs['Normal'])
    return m
def avatar(name,mats):
    """mats: list by material slot substring -> material"""
    o,_=imp(R+name+'.fbx'); arm=[x for x in o if x.type=='ARMATURE'][0]; me=[x for x in o if x.type=='MESH']
    for x in o: x.animation_data_clear()
    for x in me:
        for i,s in enumerate(x.material_slots):
            for k,m in mats.items():
                if k in s.material.name: s.material=m
        for p in x.data.polygons: p.use_smooth=True
    return arm,me
def key(n): return n.split('.')[0]
def anim(f):
    o,a=imp(R+f); arm=[x for x in o if x.type=='ARMATURE'][0]
    for x in o: x.hide_render=True
    return arm
def pose_same(tgt,src,frame):
    s=bpy.context.scene; s.frame_set(frame); bpy.context.view_layer.update()
    W={b.name:(src.matrix_world@b.matrix).to_quaternion() for b in src.pose.bones}
    P={b.name:(src.matrix_world@b.matrix).translation for b in src.pose.bones}
    tq=tgt.matrix_world.to_quaternion().inverted(); done=0
    def rec(b):
        nonlocal done
        if b.name in W:
            t=b.matrix.translation.copy()
            m=(tq@W[b.name]).to_matrix().to_4x4(); m.translation=t
            b.matrix=m; bpy.context.view_layer.update(); done+=1
        for c in b.children: rec(c)
    for b in tgt.pose.bones:
        if b.parent is None: rec(b)
    return done,P,W
def bone(arm,n): return arm.pose.bones[n]
def rot_world(arm,n,axis,deg):
    b=arm.pose.bones[n]; q=Quaternion(axis,math.radians(deg)); wq=arm.matrix_world.to_quaternion()
    m=b.matrix.copy(); t=m.translation.copy(); r=(wq.inverted()@q@wq@m.to_quaternion()).to_matrix().to_4x4(); r.translation=t; b.matrix=r; bpy.context.view_layer.update()
def box(name,c,size,m,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=c,rotation=rot); o=bpy.context.object; o.name=name; o.scale=size; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(m); return o
def light(kind,loc,energy,col,size=.3,target=None,spot=60):
    d=bpy.data.lights.new('l',kind); d.energy=energy; d.color=col
    if kind in('SPOT','POINT'): d.shadow_soft_size=size
    if kind=='SPOT': d.spot_size=math.radians(spot); d.spot_blend=.6
    if kind=='AREA': d.size=size
    o=bpy.data.objects.new('l',d); o.location=loc; bpy.context.collection.objects.link(o)
    if target is not None: o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    return o
def cam(loc,tgt,fov=45):
    d=bpy.data.cameras.new('c'); d.angle=math.radians(fov); o=bpy.data.objects.new('c',d); bpy.context.collection.objects.link(o)
    o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o; return o
def render(p,w=960,h=432,samples=48):
    s=bpy.context.scene; s.render.resolution_x=w; s.render.resolution_y=h; s.cycles.samples=samples; s.render.filepath=p; s.render.image_settings.file_format='JPEG'; s.render.image_settings.quality=88; bpy.ops.render.render(write_still=True)
OLIVE=(.62,.66,.40)
def teniente(): 
    return avatar('Military_Male_05',{'body':mat('ub',R+'sm022_body_color_acu.tga',OLIVE,normal=R+'sm022_body_normal.tga',sat=.7),'head':mat('uh',R+'sm022_head_color_acu.tga',(.95,.92,.85),normal=R+'sm022_head_normal.tga',rough=.6)})
