extends RefCounted
## Aspecto de Leo: pelaje gris plomo (shader + capas de pelo corto), ojos con pupila vertical y
## bigotes. Se arma una sola vez desde leo.gd; nada de esto asigna memoria por cuadro.

const FUR_SHADER := preload("res://shaders/leo_fur.gdshader")
const SHELL_SHADER := preload("res://shaders/leo_fur_shell.gdshader")
const EYE_SHADER := preload("res://shaders/leo_eye.gdshader")
const WHISKER_SHADER := preload("res://shaders/leo_whisker.gdshader")
## Capas de pelo sobre la malla (0 = solo el sombreado base). Cuestan una pasada de 1.600 vértices cada una.
const SHELLS := 4
const HEAD_BONE := "Bone_003"
## Dónde van los ojos (espacio del esqueleto, X adelante, Z arriba, pose de reposo).
const EYE_POINTS := [Vector3(0.278, 0.024, 0.296), Vector3(0.278, -0.024, 0.296)]
const EYE_RADIUS := 0.0085
## Raíz de los bigotes (espacio del esqueleto) y su largo.
const WHISKER_ROOT := Vector3(0.322, 0.017, 0.268)
const WHISKER_LENGTH := 0.038
## Medio grosor real de un bigote en la raíz (m); el sombreador lo afina hacia la punta.
const WHISKER_HALF_WIDTH := 0.00028
const WHISKER_SEGMENTS := 4


## Reemplaza los materiales planos de «Fur» y «WhiteFur» por el pelaje con capas.
static func apply_fur(model: Node3D, shells: int = SHELLS) -> void:
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var mi := node as MeshInstance3D
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var old := mi.mesh.surface_get_material(i)
            var kind := old.resource_name if old else ""
            if kind == "Fur":
                mi.set_surface_override_material(i, _fur_material(true, shells))
            elif kind == "WhiteFur":
                mi.set_surface_override_material(i, _fur_material(false, shells))
            elif kind == "Pink":
                # Nariz y orejas: rosa apagado (el plano era muy saturado).
                var pink := StandardMaterial3D.new()
                pink.albedo_color = Color(0.74, 0.52, 0.52)
                pink.roughness = 0.8
                mi.set_surface_override_material(i, pink)


static func _fur_material(tabby: bool, shells: int) -> ShaderMaterial:
    # Leo es gris plomo liso, sin rayas (decisión de Chris). «tabby» distingue solo
    # las dos superficies del modelo: el lomo («Fur») y el pecho/patas («WhiteFur»).
    var base := Color(0.40, 0.42, 0.45) if tabby else Color(0.50, 0.52, 0.55)
    var stripe := base
    var belly := Color(0.50, 0.52, 0.55)
    var amount := 0.0
    var next: Material = null
    # Se arma de la capa más alta a la más baja para encadenar con next_pass.
    for n in range(shells, 0, -1):
        var shell := ShaderMaterial.new()
        shell.shader = SHELL_SHADER
        shell.set_shader_parameter("layer", float(n) / shells)
        shell.set_shader_parameter("base_color", base)
        shell.set_shader_parameter("stripe_color", stripe)
        shell.set_shader_parameter("belly_color", belly)
        shell.set_shader_parameter("stripe_amount", amount)
        shell.next_pass = next
        next = shell
    var mat := ShaderMaterial.new()
    mat.shader = FUR_SHADER
    mat.set_shader_parameter("base_color", base)
    mat.set_shader_parameter("stripe_color", stripe)
    mat.set_shader_parameter("belly_color", belly)
    mat.set_shader_parameter("stripe_amount", amount)
    mat.set_shader_parameter("rim_strength", 0.1)
    mat.next_pass = next
    return mat


## Ojos con iris verde y pupila vertical. Devuelve el material (ambos ojos lo comparten)
## para que leo_body.gd dilate la pupila.
static func add_eyes(skeleton: Skeleton3D) -> ShaderMaterial:
    var head := skeleton.find_bone(HEAD_BONE)
    if head < 0:
        return null
    var attachment := _attachment(skeleton, "Eyes")
    var head_rest := skeleton.get_bone_global_rest(head)
    var material := ShaderMaterial.new()
    material.shader = EYE_SHADER
    var mesh := SphereMesh.new()
    mesh.radius = EYE_RADIUS
    mesh.height = EYE_RADIUS * 2.0
    mesh.radial_segments = 14
    mesh.rings = 8
    # +Z local = adelante del esqueleto (+X), +Y local = arriba (+Z).
    var eye_basis := head_rest.basis.inverse() * Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
    for point: Vector3 in EYE_POINTS:
        var eye := MeshInstance3D.new()
        eye.mesh = mesh
        eye.material_override = material
        eye.transform = Transform3D(eye_basis, head_rest.affine_inverse() * point)
        eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        attachment.add_child(eye)
    return material


## Tres bigotes finos por lado, curvos hacia abajo. Son cintas que miran a la cámara: no bajan de un
## píxel de ancho, pero se transparentan en la misma proporción, así de lejos se borran sin parpadear.
static func add_whiskers(skeleton: Skeleton3D) -> void:
    var head := skeleton.find_bone(HEAD_BONE)
    if head < 0:
        return
    var attachment := _attachment(skeleton, "Whiskers")
    var inverse := skeleton.get_bone_global_rest(head).affine_inverse()
    var vertices := PackedVector3Array()
    var tangents := PackedVector3Array()
    var uvs := PackedVector2Array()
    var indices := PackedInt32Array()
    for side: float in [1.0, -1.0]:
        for k in 3:
            var spread: float = [-0.28, 0.0, 0.28][k]
            var root := WHISKER_ROOT * Vector3(1, side, 1) + Vector3(0, 0, (1 - k) * 0.006)
            var points := PackedVector3Array()
            for i in WHISKER_SEGMENTS + 1:
                var u := float(i) / WHISKER_SEGMENTS
                var dir := Vector3(0.1, side * (0.9 + 0.4 * spread), spread * 0.45 - 0.4 * u * u).normalized()
                points.append(inverse * (root + dir * WHISKER_LENGTH * u))
            for i in points.size():
                var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
                var base := vertices.size()
                for edge: float in [-1.0, 1.0]:
                    vertices.append(points[i])
                    tangents.append(along.normalized())
                    uvs.append(Vector2(float(i) / WHISKER_SEGMENTS, edge))
                if i > 0:
                    indices.append_array([base - 2, base - 1, base, base - 1, base + 1, base])
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = tangents
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var material := ShaderMaterial.new()
    material.shader = WHISKER_SHADER
    material.set_shader_parameter("half_width", WHISKER_HALF_WIDTH)
    mesh.surface_set_material(0, material)
    var whiskers := MeshInstance3D.new()
    whiskers.mesh = mesh
    whiskers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    attachment.add_child(whiskers)


static func _attachment(skeleton: Skeleton3D, node_name: String) -> BoneAttachment3D:
    var attachment := BoneAttachment3D.new()
    attachment.name = node_name
    attachment.bone_name = HEAD_BONE
    skeleton.add_child(attachment)
    return attachment
