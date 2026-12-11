# Registro de una conversión hecha una vez (queda como referencia).
# Pasa a Leo de unidades diminutas (armadura x100, Model x0,1) a metros reales, sin escalas
# en los nodos: la piel (skinning) en GPU móvil es más fiable así. Antes el esqueleto tenía
# huesos de 0,005 y vértices de 0,05, y en el teléfono las patas no se movían.
#   godot --headless --path . -s res://tools/rescale_leo.gd -- <leo_original.glb> <salida.glb>
extends SceneTree
const K := 10.0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var src: Node3D = (load(args[0]) as PackedScene).instantiate() if args[0].begins_with("res://") else _load_glb(args[0])
    var sk := src.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var ap := src.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    # Huesos: posiciones de reposo x K.
    for i in sk.get_bone_count():
        var r := sk.get_bone_rest(i)
        r.origin *= K
        sk.set_bone_rest(i, r)
    sk.reset_bone_poses()
    # Sin los adjuntos que dejó el importador.
    for c in sk.get_children():
        if c is BoneAttachment3D:
            c.free()
    # Malla: vértices x K.
    var old := mi.mesh as ArrayMesh
    var mesh := ArrayMesh.new()
    for s in old.get_surface_count():
        var arrays := old.surface_get_arrays(s)
        var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        for j in v.size():
            v[j] *= K
        arrays[Mesh.ARRAY_VERTEX] = v
        # Datos para el pelaje (leo_fur.gdshader): posición de reposo en UV/UV2 (el
        # skinning mueve VERTEX, y las rayas no deben nadar) y normal suave en COLOR.
        var uv := PackedVector2Array()
        var uv2 := PackedVector2Array()
        var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var smooth := {}
        for j in v.size():
            uv.append(Vector2(v[j].x, v[j].y))
            uv2.append(Vector2(v[j].z, 0.0))
            var key := Vector3i((v[j] * 1000.0).round())
            smooth[key] = smooth.get(key, Vector3.ZERO) + n[j]
        var col := PackedColorArray()
        for j in v.size():
            var sn: Vector3 = smooth[Vector3i((v[j] * 1000.0).round())].normalized()
            col.append(Color(sn.x * 0.5 + 0.5, sn.y * 0.5 + 0.5, sn.z * 0.5 + 0.5, 1.0))
        arrays[Mesh.ARRAY_TEX_UV] = uv
        arrays[Mesh.ARRAY_TEX_UV2] = uv2
        arrays[Mesh.ARRAY_COLOR] = col
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        mesh.surface_set_material(s, old.surface_get_material(s))
        mesh.surface_set_name(s, old.surface_get_name(s))
    mi.mesh = mesh
    var skin := Skin.new()
    for i in mi.skin.get_bind_count():
        var b := mi.skin.get_bind_pose(i)
        b.origin *= K
        skin.add_bind(mi.skin.get_bind_bone(i), b)
    mi.skin = skin
    # Animaciones: pistas de posición x K.
    for lib_name in ap.get_animation_library_list():
        var lib := ap.get_animation_library(lib_name)
        for an in lib.get_animation_list():
            var a := lib.get_animation(an)
            for t in a.get_track_count():
                if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
                    for k in a.track_get_key_count(t):
                        a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) * K)
    # Escalas de nodos a 1.
    for n in src.find_children("*", "Node3D", true, false):
        if n.scale != Vector3.ONE and n != sk:
            n.scale = Vector3.ONE
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    print("append ", doc.append_from_scene(src, state))
    print("write ", doc.write_to_filesystem(state, args[1]))
    quit()

func _load_glb(path: String) -> Node3D:
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    doc.append_from_file(path, state)
    return doc.generate_scene(state) as Node3D
