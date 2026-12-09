extends SceneTree
## Arma la escopeta de caza (dos cañones superpuestos, culata de nogal, caja grabada) con mallas simples y la
## exporta a assets/weapons/shotgun.glb. Mismo marco que el modelo anterior: boca hacia +Z, culata en -Z, ~1 m.
## Uso: python3 tools/make_shotgun_textures.py && godot --headless --path . -s res://tools/build_shotgun_model.gd
const SRC := "res://tools/shotgun_src/"
var WOOD: Texture2D
var STEEL: Texture2D

var _root: Node3D


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    WOOD = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(SRC + "shotgun_wood.png")))
    STEEL = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(SRC + "shotgun_steel.png")))
    _root = Node3D.new()
    _root.name = "shotgun"
    var wood := _material(Color(1, 1, 1), WOOD, 0.0, 0.42)
    wood.clearcoat_enabled = true
    wood.clearcoat = 0.35
    var blued := _material(Color(0.07, 0.09, 0.15), null, 0.3, 0.3)
    var steel := _material(Color(0.72, 0.72, 0.76), STEEL, 0.3, 0.5)
    var gold := _material(Color(0.95, 0.72, 0.22), null, 0.5, 0.3)
    var rubber := _material(Color(0.08, 0.07, 0.06), null, 0.0, 0.8)

    # Culata (perfil lateral z, y) con empuñadura de pistola suave.
    _prism("Culata", [Vector2(0.05, 0.1), Vector2(-0.12, 0.098), Vector2(-0.2, 0.092), Vector2(-0.272, 0.085), Vector2(-0.285, 0.075),
        Vector2(-0.292, -0.065), Vector2(-0.27, -0.074), Vector2(-0.2, -0.052), Vector2(-0.12, -0.03), Vector2(-0.065, -0.022),
        Vector2(-0.04, -0.04), Vector2(-0.02, -0.058), Vector2(0.0, -0.06), Vector2(0.02, -0.045), Vector2(0.04, -0.02), Vector2(0.05, 0.0)], 0.034, wood)
    # Quijera / contrachapa de la culata: franja fina del mismo nogal, más angosta, da relieve.
    _box("Cantonera", Vector3(0.036, 0.168, 0.012), Vector3(0, 0.0, -0.287), Vector3(-5.0, 0, 0), rubber)
    # Caja (receptor) de acero grabado y bloque de las recámaras.
    _box("Caja", Vector3(0.038, 0.082, 0.18), Vector3(0, 0.067, 0.115), Vector3.ZERO, steel)
    _box("Recamaras", Vector3(0.034, 0.05, 0.08), Vector3(0, 0.081, 0.245), Vector3.ZERO, blued)
    # Cañones superpuestos con cintilla ventilada entre ellos y mira de bronce.
    _cylinder("CanonSuperior", 0.0138, 0.56, Vector3(0, 0.095, 0.44), blued)
    _cylinder("CanonInferior", 0.0138, 0.56, Vector3(0, 0.066, 0.44), blued)
    _box("Cintilla", Vector3(0.007, 0.034, 0.5), Vector3(0, 0.0805, 0.47), Vector3.ZERO, blued)
    _box("CintillaSuperior", Vector3(0.009, 0.004, 0.5), Vector3(0, 0.1115, 0.47), Vector3.ZERO, blued)
    _sphere("Mira", 0.005, Vector3(0, 0.1155, 0.715), gold)
    # Guardamonte (aro) y gatillo dorado.
    var guard := MeshInstance3D.new()
    guard.name = "Guardamonte"
    var torus := TorusMesh.new()
    torus.inner_radius = 0.031
    torus.outer_radius = 0.041
    guard.mesh = torus
    guard.material_override = blued
    guard.rotation_degrees = Vector3(0, 0, 90)
    guard.position = Vector3(0, -0.032, 0.05)
    guard.scale = Vector3(0.6, 1.0, 1.0)
    _root.add_child(guard)
    _box("Gatillo", Vector3(0.006, 0.026, 0.006), Vector3(0, -0.008, 0.052), Vector3(-18, 0, 0), gold)
    _box("Seguro", Vector3(0.014, 0.006, 0.022), Vector3(0, 0.1085, 0.03), Vector3.ZERO, gold)
    # Antebrazo de nogal con cuadrícula (perfil lateral).
    _prism("Antebrazo", [Vector2(0.26, 0.072), Vector2(0.5, 0.072), Vector2(0.506, 0.046), Vector2(0.47, 0.018), Vector2(0.31, 0.012), Vector2(0.272, 0.034)], 0.04, wood)

    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/weapons"))
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var error := doc.append_from_scene(_root, state)
    if error == OK:
        error = doc.write_to_filesystem(state, ProjectSettings.globalize_path("res://assets/weapons/shotgun.glb"))
    print("exportado: ", error)
    quit()


func _material(color: Color, texture: Texture2D, metallic: float, roughness: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.albedo_texture = texture
    m.metallic = metallic
    m.roughness = roughness
    return m


func _add(mesh: Mesh, node_name: String, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
    var mi := MeshInstance3D.new()
    mi.name = node_name
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = rot_deg
    _root.add_child(mi)


func _box(node_name: String, size: Vector3, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    _add(mesh, node_name, pos, rot_deg, mat)


func _cylinder(node_name: String, radius: float, length: float, pos: Vector3, mat: Material) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = length
    mesh.radial_segments = 20
    mesh.rings = 1
    _add(mesh, node_name, pos, Vector3(90, 0, 0), mat)


func _sphere(node_name: String, radius: float, pos: Vector3, mat: Material) -> void:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    _add(mesh, node_name, pos, Vector3.ZERO, mat)


## Prisma a partir de un perfil lateral (z, y) con grosor en X. El perfil puede ser cóncavo.
func _prism(node_name: String, profile: Array, thickness: float, mat: Material) -> void:
    var pts := PackedVector2Array(profile)
    var tris := Geometry2D.triangulate_polygon(pts)
    if tris.is_empty():
        push_error("perfil inválido: " + node_name)
        return
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var half := thickness * 0.5
    var min_z := INF
    var max_z := -INF
    for p in pts:
        min_z = minf(min_z, p.x)
        max_z = maxf(max_z, p.x)
    var uv := func(p: Vector2) -> Vector2: return Vector2((p.x - min_z) / (max_z - min_z), 0.5 - p.y * 2.0)
    # Caras laterales (+X y -X).
    for side in [1.0, -1.0]:
        for i in range(0, tris.size(), 3):
            var order := [0, 1, 2] if side > 0 else [0, 2, 1]
            for k in order:
                var p := pts[tris[i + k]]
                st.set_normal(Vector3(side, 0, 0))
                st.set_uv(uv.call(p))
                st.add_vertex(Vector3(side * half, p.y, p.x))
    # Contorno.
    for i in pts.size():
        var a := pts[i]
        var b := pts[(i + 1) % pts.size()]
        var edge := Vector3(0, b.y - a.y, b.x - a.x)
        var n := edge.cross(Vector3.RIGHT).normalized()
        for corner in [[a, half], [b, half], [b, -half], [a, half], [b, -half], [a, -half]]:
            var p: Vector2 = corner[0]
            st.set_normal(n)
            st.set_uv(uv.call(p))
            st.add_vertex(Vector3(corner[1], p.y, p.x))
    var mesh := st.commit()
    _add(mesh, node_name, Vector3.ZERO, Vector3.ZERO, mat)
