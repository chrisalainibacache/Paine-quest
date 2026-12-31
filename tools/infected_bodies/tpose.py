import bpy
from mathutils import Vector,Matrix,Quaternion
def tpose(arm,meshes):
    """Rocketbox viene en A con codos doblados; los movimientos del juego (UAL) suponen brazos en T."""
    bpy.context.view_layer.objects.active=arm; pb=arm.pose.bones
    H=lambda n:(pb[n].head).copy()
    def rot(n,q):
        b=pb[n]; h=b.head.copy(); b.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@b.matrix; bpy.context.view_layer.update()
    def al(n,c,d): rot(n,(H(c)-H(n)).rotation_difference(Vector(d)))
    for S,s in (('L',1),('R',-1)):
        p='Bip01 '+S+' '; X=(s,0,0)
        al(p+'UpperArm',p+'Forearm',X); al(p+'Forearm',p+'Hand',X); al(p+'Hand',p+'Finger2',X)
        v=H(p+'Finger4')-H(p+'Finger1'); v.x=0; q=v.rotation_difference(Vector((0,1,0))); print(S,'giro palma',round(q.angle*57.3),q.axis)
        a=q.angle*(1 if q.axis.x>0 else -1)
        rot(p+'Forearm',Quaternion((1,0,0),a*.5)); 
        v=H(p+'Finger4')-H(p+'Finger1'); v.x=0; rot(p+'Hand',v.rotation_difference(Vector((0,1,0))))
        for f in '1234':
            al(p+'Finger'+f,p+'Finger'+f+'1',X)
            if p+'Finger'+f+'2' in pb: al(p+'Finger'+f+'1',p+'Finger'+f+'2',X)
        al(p+'Finger0',p+'Finger01',(s*.78,-.42,-.46))
        if p+'Finger02' in pb: al(p+'Finger01',p+'Finger02',(s*.78,-.42,-.46))
    for o in meshes:
        md=[m for m in o.modifiers if m.type=='ARMATURE'][0]
        if o.data.shape_keys: continue
        bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.modifier_apply(modifier=md.name)
        o.modifiers.new('a','ARMATURE').object=arm
    bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode='OBJECT')
