extends RefCounted
## Aspecto de Leo: pelaje gris plomo (shader + capas de pelo corto), ojos con pupila vertical y
## bigotes. Se arma una sola vez desde leo.gd; nada de esto asigna memoria por cuadro.

const FUR_SHADER := preload("res://shaders/leo_fur.gdshader")
const SHELL_SHADER := preload("res://shaders/leo_fur_shell.gdshader")
const EYE_SHADER := preload("res://shaders/leo_eye.gdshader")
## Capas de pelo sobre la malla (0 = solo el sombreado base). Cuestan una pasada de 1.600 vértices cada una.
const SHELLS := 4
const HEAD_BONE := "Bone_003"
## Dónde van los ojos (espacio del esqueleto, X adelante, Z arriba, pose de reposo).
const EYE_POINTS := [Vector3(0.278, 0.024, 0.296), Vector3(0.278, -0.024, 0.296)]
const EYE_RADIUS := 0.0085
## Raíz de los bigotes (espacio del esqueleto) y su largo.
const WHISKER_ROOT := Vector3(0.322, 0.017, 0.268)
const WHISKER_LENGTH := 0.085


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


## Tres bigotes finos por lado (líneas de 1 píxel, ligeramente curvas hacia abajo).
static func add_whiskers(skeleton: Skeleton3D) -> void:
    var head := skeleton.find_bone(HEAD_BONE)
    if head < 0:
        return
    var attachment := _attachment(skeleton, "Whiskers")
    var head_rest := skeleton.get_bone_global_rest(head)
    var inverse := head_rest.affine_inverse()
    var vertices := PackedVector3Array()
    var colors := PackedColorArray()
    var spreads := [-0.28, 0.0, 0.28]
    for side in [1.0, -1.0]:
        for k in 3:
            var spread: float = spreads[k]
            var root := WHISKER_ROOT + Vector3(0, 0.0, 0.0)
            root.y *= side
            root.z += (1 - k) * 0.006
            var previous := root
            for seg in 3:
                var u := float(seg + 1) / 3.0
                var dir := Vector3(0.45, side * (0.9 + 0.4 * spread), spread * 0.45 - 0.55 * u * u).normalized()
                var point := root + dir * WHISKER_LENGTH * u + Vector3(0, 0, -0.012 * u * u)
                vertices.append(inverse * previous)
                vertices.append(inverse * point)
                var fade := 1.0 - 0.6 * u
                colors.append(Color(0.92, 0.92, 0.9, 0.85 * fade))
                colors.append(Color(0.92, 0.92, 0.9, 0.85 * (fade - 0.2)))
                previous = point
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_COLOR] = colors
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.vertex_color_use_as_albedo = true
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
