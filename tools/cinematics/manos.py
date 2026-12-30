"""Manos con más forma para los primeros planos: subdivide solo las manos de Isabella y conserva huesos y textura.
Uso: python3 manos.py <nivel derecha> <nivel izquierda> <salida.glb>"""
import bpy,bmesh,sys,numpy as np
nd,ni,out=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; HOM=len(sys.argv)>4; COR=float(sys.argv[5]) if HOM else .625   # otro personaje: archivo y corte de la muñeca
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[4] if HOM else '/home/claude/paine-quest/assets/characters/isabella/isabella.glb')
ro=[o for o in bpy.data.objects if o.type=='MESH' and o.vertex_groups][0] if HOM else bpy.data.objects['Ropa']; NOM=ro.name; arm=ro.find_armature()
for o in list(bpy.data.objects):
    if o not in(ro,arm): bpy.data.objects.remove(o,do_unlink=True)
def sel(*os):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os: o.select_set(True)
    bpy.context.view_layer.objects.active=os[0]
partes=[]
def separar(signo,nivel):
    global ro
    b=bmesh.new(); b.from_mesh(ro.data); F=[f for f in b.faces if f.calc_center_median().x*signo>.625]; b.free()
    idx={f.index for f in F} if False else None
    me=ro.data; sel(ro); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.object.mode_set(mode='OBJECT')
    for f in me.polygons: f.select=f.center.x*signo>COR
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='SELECTED'); bpy.ops.object.mode_set(mode='OBJECT')
    m=[o for o in bpy.context.selected_objects if o is not ro][0]; sel(m)
    if m.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=2e-5); bpy.ops.mesh.tris_convert_to_quads(face_threshold=.9,shape_threshold=.9,uvs=True); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    n0=len(m.data.polygons); P=np.array([v.co[:] for v in m.data.vertices]); base=P.copy()
    # compensa lo que encoge la subdivisión: los vértices de antes quedan casi donde estaban
    for _ in range(2):
        s=m.modifiers.new('S','SUBSURF'); s.levels=1; s.uv_smooth='PRESERVE_BOUNDARIES'; m.modifiers.move(len(m.modifiers)-1,0); arm_m=[x for x in m.modifiers if x.type=='ARMATURE']
        for x in arm_m: x.show_viewport=False
        dg=bpy.context.evaluated_depsgraph_get(); ev=m.evaluated_get(dg).to_mesh(); Q=np.array([v.co[:] for v in list(ev.vertices)[:len(P)]]); m.evaluated_get(dg).to_mesh_clear(); m.modifiers.remove(s)
        P=P+(base-Q)*.62
        for v,c in zip(m.data.vertices,P): v.co=c
        m.data.update()
        for x in arm_m: x.show_viewport=True
    if nivel:
        s=m.modifiers.new('S','SUBSURF'); s.levels=nivel; s.render_levels=nivel; s.uv_smooth='PRESERVE_BOUNDARIES'; m.modifiers.move(len(m.modifiers)-1,0); bpy.ops.object.modifier_apply(modifier='S')
    for f in m.data.polygons: f.use_smooth=True
    print('mano',signo,n0,'->',sum(len(f.vertices)-2 for f in m.data.polygons),'triángulos'); partes.append(m)
separar(-1,nd); separar(1,ni)
sel(ro,*partes); bpy.ops.object.join(); ro.name=NOM
if not HOM:
  UM,VM=.18,.262; mano=bpy.data.materials.new('isa_manos'); ro.data.materials.append(mano); k=len(ro.data.materials)-1; uv=ro.data.uv_layers[0].data
  for f in ro.data.polygons:   # la piel de las manos pasa a su propia textura (mitad izquierda: mano derecha)
      if abs(f.center.x)<.62 or max(1-uv[l].uv[1] for l in f.loop_indices)>VM: continue
      f.material_index=k
      for l in f.loop_indices:
        u,w=uv[l].uv; izq=f.center.x>0; uv[l].uv=(((u-(1-UM))/UM*.5+.5) if izq else u/UM*.5, 1-(1-w)/VM)
for i in bpy.data.images: i.scale(4,4)
sel(arm,ro); bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_image_format='NONE',export_tangents=False)
print('total',sum(len(f.vertices)-2 for f in ro.data.polygons))
