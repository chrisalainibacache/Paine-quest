extends RefCounted
## Objetos de una escena en vivo, armados con una descripción corta (escena.json): el teléfono, cajas, cilindros, esferas, láminas con
## imagen, armas del juego. Los usa live_troupe.gd.


const DUST := preload("res://levels/kit/live/dust_burst.gd")
const BLOOD := preload("res://levels/kit/live/blood_spray.gd")
const FLOOD := preload("res://levels/kit/live/blood_flood.gd")


static func vector(a: Array) -> Vector3:
    return Vector3(a[0], a[1], a[2])


static func color(a: Array) -> Color:
    return Color(a[0], a[1], a[2], a[3] if a.size() > 3 else 1.0)


static func build(spec: Dictionary, folder: String) -> Node3D:
    var node: Node3D
    if spec.has("telefono"):
        node = _phone(load(folder.path_join(spec["telefono"])))
    elif spec.has("polvo"):
        node = DUST.new()
        node.call("build", float(spec.get("radio", 1.0)))
    elif spec.has("sangre"):   # salpica hacia -X cuando el plano la nombra en `polvo`
        node = BLOOD.new()
    elif spec.has("sangrerio"):   # la del final de «El vagón»: gotas.json y sangre_*.png de su carpeta; también va en `polvo`
        node = FLOOD.new()
        node.call("build", folder)
    elif spec.has("escena"):
        node = Node3D.new()
        node.add_child((load(spec["escena"]) as PackedScene).instantiate())
    elif spec.has("piezas"):
        node = Node3D.new()
        for piece: Dictionary in spec["piezas"]:
            node.add_child(build(piece, folder))
    else:
        node = _shape(spec, folder)
    for visual: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false):
        visual.layers = 3
    if node is VisualInstance3D:
        (node as VisualInstance3D).layers = 3
    if spec.has("p"):
        node.position = vector(spec["p"])
    if spec.has("q"):
        node.quaternion = Quaternion(spec["q"][1], spec["q"][2], spec["q"][3], spec["q"][0]).normalized()
    if spec.has("rot"):
        node.rotation_degrees = vector(spec["rot"])
    return node


static func _shape(spec: Dictionary, folder: String) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    if spec.has("caja"):
        var box := BoxMesh.new()
        box.size = vector(spec["caja"])
        node.mesh = box
    elif spec.has("cil"):   # [radio arriba, radio abajo, alto]
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = spec["cil"][0]
        cylinder.bottom_radius = spec["cil"][1]
        cylinder.height = spec["cil"][2]
        cylinder.radial_segments = 20
        node.mesh = cylinder
    elif spec.has("esfera"):
        var ball := SphereMesh.new()
        ball.radius = spec["esfera"]
        ball.height = float(spec["esfera"]) * 2.0
        node.mesh = ball
    else:
        var quad := QuadMesh.new()
        quad.size = Vector2(spec["cuadro"][0], spec["cuadro"][1])
        node.mesh = quad
    var material := StandardMaterial3D.new()
    material.albedo_color = color(spec.get("col", [1, 1, 1]))
    material.roughness = spec.get("rug", 0.8)
    material.metallic = spec.get("met", 0.0)
    if spec.has("png"):
        material.albedo_texture = load(folder.path_join(spec["png"]))
        material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    if spec.get("alfa", false) or spec.get("suma", false):
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.cull_mode = BaseMaterial3D.CULL_DISABLED
    if spec.get("suma", false):
        material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    if spec.get("plano", false):
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    if spec.get("mira_camara", false):
        material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    material.render_priority = int(spec.get("orden", 0))
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if spec.get("sombra", true) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return node


## Cambia la imagen de un objeto (la pantalla del teléfono, la hoja de la libreta).
static func set_picture(node: Node3D, picture: Texture2D) -> void:
    var face := node.get_node_or_null("Pantalla") as MeshInstance3D
    if face == null:
        face = node as MeshInstance3D
    var material := face.material_override as StandardMaterial3D
    if material.albedo_texture != picture:
        material.albedo_texture = picture


static func set_opacity(node: Node3D, value: float) -> void:
    for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
        var material := mesh.material_override as StandardMaterial3D
        if material != null:
            material.albedo_color.a = value


## Teléfono de esquinas redondas: pantalla encendida, tapa con sus cámaras y canto de metal. 7,3 × 15,2 cm.
static func _phone(picture: Texture2D) -> Node3D:
    var node := Node3D.new()
    var w := 0.0365
    var h := 0.0760
    var r := 0.0095
    var z := 0.0042
    var edge: PackedVector2Array = []
    for corner in 4:
        var center := Vector2([w - r, r - w, r - w, w - r][corner], [h - r, h - r, r - h, r - h][corner])
        for i in 9:
            edge.append(center + Vector2.from_angle(PI / 2.0 * (corner + i / 8.0)) * r)
    var n := edge.size()
    for front: bool in [true, false]:
        var tool := SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in n:
            for v: Vector2 in ([Vector2.ZERO, edge[(i + 1) % n], edge[i]] if front else [Vector2.ZERO, edge[i], edge[(i + 1) % n]]):
                tool.set_uv(Vector2(0.5 + v.x / w * 0.5, 0.5 - v.y / h * 0.5))
                tool.set_normal(Vector3(0, 0, 1.0 if front else -1.0))
                tool.add_vertex(Vector3(v.x * 0.985, v.y * 0.992, z if front else -z))
        var face := MeshInstance3D.new()
        face.name = "Pantalla" if front else "Tapa"
        face.mesh = tool.commit()
        var material := StandardMaterial3D.new()
        if front:
            material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            material.albedo_texture = picture
            material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        else:
            material.albedo_color = Color(0.045, 0.05, 0.06)
            material.roughness = 0.38
            material.metallic = 0.2
        face.material_override = material
        node.add_child(face)
    var side := SurfaceTool.new()
    side.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in n:
        var a := edge[i]
        var b := edge[(i + 1) % n]
        var ring := [Vector3(a.x * 0.985, a.y * 0.992, z), Vector3(b.x * 0.985, b.y * 0.992, z), Vector3(a.x, a.y, z * 0.55), Vector3(b.x, b.y, z * 0.55),
            Vector3(a.x, a.y, -z * 0.55), Vector3(b.x, b.y, -z * 0.55), Vector3(a.x * 0.985, a.y * 0.992, -z), Vector3(b.x * 0.985, b.y * 0.992, -z)]
        for k in 3:
            for v: Vector3 in [ring[2 * k], ring[2 * k + 1], ring[2 * k + 2], ring[2 * k + 1], ring[2 * k + 3], ring[2 * k + 2]]:
                side.set_normal(Vector3(v.x, v.y, 0).normalized())
                side.add_vertex(v)
    var rim := MeshInstance3D.new()
    rim.mesh = side.commit()
    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color(0.17, 0.18, 0.20)
    metal.metallic = 0.7
    metal.roughness = 0.35
    metal.cull_mode = BaseMaterial3D.CULL_DISABLED
    rim.material_override = metal
    node.add_child(rim)
    for lens: Array in [[0.021, 0.056, 0.0075], [0.021, 0.036, 0.0075], [0.006, 0.056, 0.003]]:
        var glass := _shape({"cil": [lens[2], lens[2], 0.0022], "col": [0.01, 0.01, 0.015], "rug": 0.12, "met": 0.3}, "")
        glass.rotation = Vector3(PI / 2, 0, 0)
        glass.position = Vector3(lens[0], lens[1], -z - 0.0008)
        node.add_child(glass)
    return node
