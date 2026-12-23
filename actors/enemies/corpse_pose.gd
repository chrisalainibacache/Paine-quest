extends RefCounted
## Poses fijas de cadáveres decorativos (infected.gd, start_state «corpse»).
## «sit_wall»: sentado contra una pared (la espalda hacia atrás del modelo), cabeza caída, una pierna estirada,
## la otra doblada, un brazo muerto en el suelo y el otro sobre el regazo. Las direcciones se dan en el espacio del
## modelo (adelante = +Z, izquierda = +X, arriba = +Y), así sirve con cualquier esqueleto humanoide.

## Altura de la pelvis sentado, como fracción de la altura de la pelvis de pie.
const SIT_HIPS_FRACTION := 0.15


## Siembra la pose sentada. `model` es el nodo del modelo (para pasar del espacio del modelo al del esqueleto).
static func sit_wall(skeleton: Skeleton3D, model: Node3D) -> void:
    skeleton.reset_bone_poses()
    var to_model := model.global_transform.affine_inverse() * skeleton.global_transform
    var hips := skeleton.find_bone("Hips")
    if hips < 0:
        return
    # Pelvis casi al ras del suelo (se conserva su posición adelante/atrás y de lado).
    var hips_model := to_model * skeleton.get_bone_global_pose(hips).origin
    var target_model := Vector3(hips_model.x, hips_model.y * SIT_HIPS_FRACTION, hips_model.z)
    var target_skel := to_model.affine_inverse() * target_model
    var parent := skeleton.get_bone_parent(hips)
    var parent_pose := skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
    skeleton.set_bone_pose_position(hips, parent_pose.affine_inverse() * target_skel)

    # Torso desplomado hacia adelante y a un lado; la cabeza cae más.
    _aim(skeleton, to_model, "Spine", "Chest", Vector3(0.10, 1.0, 0.16))
    _aim(skeleton, to_model, "Neck", "Head", Vector3(0.34, 0.93, 0.2))
    # Pierna izquierda doblada con la rodilla arriba, pierna derecha estirada y abierta.
    _aim(skeleton, to_model, "LeftUpperLeg", "LeftLowerLeg", Vector3(0.18, 0.62, 0.77))
    _aim(skeleton, to_model, "LeftLowerLeg", "LeftFoot", Vector3(0.22, -0.85, 0.45))
    _aim(skeleton, to_model, "LeftFoot", "LeftToes", Vector3(0.12, -0.10, 1.0))
    _aim(skeleton, to_model, "RightUpperLeg", "RightLowerLeg", Vector3(-0.42, -0.06, 0.9))
    _aim(skeleton, to_model, "RightLowerLeg", "RightFoot", Vector3(-0.50, -0.02, 0.86))
    _aim(skeleton, to_model, "RightFoot", "RightToes", Vector3(-0.30, 0.65, 0.65))
    # Brazo derecho sobre el regazo (sujetando el arma); el izquierdo cuelga muerto hasta el suelo.
    _aim(skeleton, to_model, "RightUpperArm", "RightLowerArm", Vector3(-0.12, -0.95, 0.2))
    _aim(skeleton, to_model, "RightLowerArm", "RightHand", Vector3(-0.1, -0.25, 0.95))
    _aim(skeleton, to_model, "LeftUpperArm", "LeftLowerArm", Vector3(0.35, -0.92, 0.05))
    _aim(skeleton, to_model, "LeftLowerArm", "LeftHand", Vector3(0.45, -0.85, 0.15))


## «sit_seat»: sentado en un asiento de coche (pelvis a la altura de la banca), torso casi erguido con la cabeza caída, muslos
## hacia adelante, pantorrillas hacia abajo y las manos sobre el regazo. `seat_height` = altura de la banca más media pelvis.
static func sit_seat(skeleton: Skeleton3D, model: Node3D, seat_height := 0.56) -> void:
    skeleton.reset_bone_poses()
    var to_model := model.global_transform.affine_inverse() * skeleton.global_transform
    var hips := skeleton.find_bone("Hips")
    if hips < 0:
        return
    var hips_model := to_model * skeleton.get_bone_global_pose(hips).origin
    var target_skel := to_model.affine_inverse() * Vector3(hips_model.x, seat_height, hips_model.z)
    var parent := skeleton.get_bone_parent(hips)
    var parent_pose := skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
    skeleton.set_bone_pose_position(hips, parent_pose.affine_inverse() * target_skel)
    _aim(skeleton, to_model, "Spine", "Chest", Vector3(0.04, 1.0, 0.10))
    _aim(skeleton, to_model, "Neck", "Head", Vector3(0.10, 0.92, 0.38))
    _aim(skeleton, to_model, "LeftUpperLeg", "LeftLowerLeg", Vector3(0.16, -0.03, 1.0))
    _aim(skeleton, to_model, "LeftLowerLeg", "LeftFoot", Vector3(0.06, -1.0, 0.12))
    _aim(skeleton, to_model, "LeftFoot", "LeftToes", Vector3(0.05, -0.15, 1.0))
    _aim(skeleton, to_model, "RightUpperLeg", "RightLowerLeg", Vector3(-0.16, -0.03, 1.0))
    _aim(skeleton, to_model, "RightLowerLeg", "RightFoot", Vector3(-0.06, -1.0, 0.12))
    _aim(skeleton, to_model, "RightFoot", "RightToes", Vector3(-0.05, -0.15, 1.0))
    # Las manos descansan sobre los muslos (antes quedaban en el aire, a los lados).
    for side: String in ["Left", "Right"]:
        var knee := _at(skeleton, to_model, side + "LowerLeg")
        var hip := _at(skeleton, to_model, side + "UpperLeg")
        _reach(skeleton, to_model, side, hip.lerp(knee, 0.62) + Vector3.UP * 0.1, Vector3(0.5 if side == "Left" else -0.5, -0.4, -0.8))


## «sit_leg»: sentado en el suelo contra la pared, apretándose el muslo izquierdo con las dos manos (don Lucho). Las piernas son las de sit_wall.
static func sit_leg(skeleton: Skeleton3D, model: Node3D) -> void:
    sit_wall(skeleton, model)
    var to_model := model.global_transform.affine_inverse() * skeleton.global_transform
    _aim(skeleton, to_model, "Spine", "Chest", Vector3(0.05, 1.0, 0.24))
    _aim(skeleton, to_model, "Neck", "Head", Vector3(0.12, 0.93, 0.36))
    var hip := _at(skeleton, to_model, "LeftUpperLeg")
    var knee := _at(skeleton, to_model, "LeftLowerLeg")
    var thigh := hip.lerp(knee, 0.68)   # sobre la rodilla: más arriba las manos quedaban en la ingle
    _reach(skeleton, to_model, "Left", thigh + Vector3(0.1, 0.05, 0.0), Vector3(0.9, -0.3, -0.4))
    _reach(skeleton, to_model, "Right", thigh + Vector3(-0.08, 0.06, 0.02), Vector3(-0.8, -0.4, -0.3))


## «prone»: boca abajo, cayó hacia adelante (la cabeza hacia donde caminaba, +Z del modelo), la cara de lado, el brazo derecho estirado y el
## izquierdo doblado junto al cuerpo. Antes se daba vuelta la muerte de espaldas y la cabeza quedaba 20 cm bajo tierra.
static func prone(skeleton: Skeleton3D, model: Node3D) -> void:
    skeleton.reset_bone_poses()
    var to_model := model.global_transform.affine_inverse() * skeleton.global_transform
    var hips := skeleton.find_bone("Hips")
    if hips < 0:
        return
    var parent := skeleton.get_bone_parent(hips)
    var parent_pose := skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
    skeleton.set_bone_pose_position(hips, parent_pose.affine_inverse() * (to_model.affine_inverse() * Vector3(0.0, 0.13, -0.25)))
    # La pelvis gira 90° hacia adelante: el frente del cuerpo queda contra el suelo.
    var tip := to_model.basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, PI / 2) * to_model.basis.orthonormalized()
    var parent_basis := parent_pose.basis.orthonormalized()
    skeleton.set_bone_pose_rotation(hips, (parent_basis.inverse() * tip * parent_basis * Basis(skeleton.get_bone_pose_rotation(hips))).get_rotation_quaternion())
    _aim(skeleton, to_model, "Spine", "Chest", Vector3(0.05, 0.05, 1.0))
    _aim(skeleton, to_model, "Neck", "Head", Vector3(0.16, -0.12, 1.0))
    var head := skeleton.find_bone("Head")
    if head >= 0:   # la mejilla en el suelo
        skeleton.set_bone_pose_rotation(head, skeleton.get_bone_pose_rotation(head) * Quaternion(Vector3.UP, 1.1))
    _aim(skeleton, to_model, "LeftUpperLeg", "LeftLowerLeg", Vector3(0.3, -0.05, -1.0))
    _aim(skeleton, to_model, "LeftLowerLeg", "LeftFoot", Vector3(0.05, 0.0, -1.0))
    _aim(skeleton, to_model, "LeftFoot", "LeftToes", Vector3(0.5, -0.12, -0.8))
    _aim(skeleton, to_model, "RightUpperLeg", "RightLowerLeg", Vector3(-0.12, -0.05, -1.0))
    _aim(skeleton, to_model, "RightLowerLeg", "RightFoot", Vector3(-0.08, 0.0, -1.0))
    _aim(skeleton, to_model, "RightFoot", "RightToes", Vector3(-0.4, -0.12, -0.9))
    _aim(skeleton, to_model, "RightUpperArm", "RightLowerArm", Vector3(-0.55, -0.12, 0.8))
    _aim(skeleton, to_model, "RightLowerArm", "RightHand", Vector3(0.1, -0.12, 1.0))
    _aim(skeleton, to_model, "LeftUpperArm", "LeftLowerArm", Vector3(0.85, -0.18, -0.35))
    _aim(skeleton, to_model, "LeftLowerArm", "LeftHand", Vector3(0.25, -0.1, 0.95))


## Giros de los brazos ya sueltos, colgando a los lados: {hueso: giro}. Los usa el moribundo al soltar la pierna.
static func loose_arms(skeleton: Skeleton3D, model: Node3D) -> Dictionary:
    var to_model := model.global_transform.affine_inverse() * skeleton.global_transform
    var bones := {}
    for bone: String in ["LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm"]:
        bones[bone] = skeleton.get_bone_pose_rotation(skeleton.find_bone(bone))
    for side: String in ["Left", "Right"]:
        var out := 1.0 if side == "Left" else -1.0
        _aim(skeleton, to_model, side + "UpperArm", side + "LowerArm", Vector3(0.42 * out, -0.88, 0.1))
        _aim(skeleton, to_model, side + "LowerArm", side + "Hand", Vector3(0.45 * out, -0.75, 0.4))
    var loose := {}
    for bone: String in bones:
        loose[bone] = skeleton.get_bone_pose_rotation(skeleton.find_bone(bone))
        skeleton.set_bone_pose_rotation(skeleton.find_bone(bone), bones[bone])
    return loose


## Dónde está un hueso, en el espacio del modelo.
static func _at(skeleton: Skeleton3D, to_model: Transform3D, bone_name: String) -> Vector3:
    return to_model * skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).origin


## Lleva la mano de ese lado a `target` (espacio del modelo) doblando el codo hacia `pole`.
static func _reach(skeleton: Skeleton3D, to_model: Transform3D, side: String, target: Vector3, pole: Vector3) -> void:
    var shoulder := _at(skeleton, to_model, side + "UpperArm")
    var upper := shoulder.distance_to(_at(skeleton, to_model, side + "LowerArm"))
    var lower := _at(skeleton, to_model, side + "LowerArm").distance_to(_at(skeleton, to_model, side + "Hand"))
    var way := target - shoulder
    var reach := clampf(way.length(), absf(upper - lower) + 0.01, upper + lower - 0.005)
    var along := way.normalized()
    var bend := (pole - along * pole.dot(along)).normalized()
    var cos_a := clampf((upper * upper + reach * reach - lower * lower) / (2.0 * upper * reach), -1.0, 1.0)
    var elbow := shoulder + along * upper * cos_a + bend * upper * sqrt(1.0 - cos_a * cos_a)
    _aim(skeleton, to_model, side + "UpperArm", side + "LowerArm", elbow - shoulder)
    _aim(skeleton, to_model, side + "LowerArm", side + "Hand", shoulder + along * reach - elbow)


## Gira el hueso por el camino más corto hasta que su hijo quede en la dirección `desired` (espacio del modelo).
static func _aim(skeleton: Skeleton3D, to_model: Transform3D, bone_name: String, child_name: String, desired: Vector3) -> void:
    var bone := skeleton.find_bone(bone_name)
    var child := skeleton.find_bone(child_name)
    if bone < 0 or child < 0:
        return
    var parent := skeleton.get_bone_parent(bone)
    var parent_basis := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
    var local_q := skeleton.get_bone_pose_rotation(bone)
    var current := parent_basis * Basis(local_q)
    var from_dir := (current * skeleton.get_bone_rest(child).origin).normalized()
    var goal := (to_model.basis.inverse() * desired).normalized()
    var turned := Basis(Quaternion(from_dir, goal)) * current
    skeleton.set_bone_pose_rotation(bone, (parent_basis.inverse() * turned).get_rotation_quaternion())


const GEAR := preload("res://actors/enemies/corpse_gear.gd")
const ATLAS: Texture2D = preload("res://assets/characters/infected/gore/corpse_atlas.png")
const BLOOD_SHADER: Shader = preload("res://actors/enemies/corpse_blood.gdshader")
## Celdas del atlas (tools/make_corpse_gore.py).
const BITE := [0, 1, 2]
const FACE := 3
const STREAK := [4, 5]
const SPLAT := [6, 7]


## Remata el cadáver sentado: rostro de infectado, mordidas con chorreras, salpicaduras, charco y manchón en la pared.
## Las heridas del cuerpo van en un shader de proyección (material_overlay) porque Compatibility no dibuja Decals; el
## charco y el manchón son planos pegados al suelo y a la pared. Va diferido: el esqueleto ya está en el árbol y posado.
## Con `alive` (moribundo que todavía habla) no se pone el rostro de infectado ni la mordida de la cabeza, ni ojos lechosos.
static func dress_sitting(zombie: Node3D, skeleton: Skeleton3D, alive := false) -> void:
    if not is_instance_valid(zombie) or not zombie.is_inside_tree():
        return
    var model := zombie.get("model") as Node3D
    var forward := (model.global_basis * Vector3.FORWARD * -1.0)
    forward.y = 0.0
    forward = forward.normalized()
    var side := forward.cross(Vector3.UP).normalized()
    var stamps: Array = []   # [hueso, desplazamiento, normal (mundo), celda, tamaño, fuerza]
    var head := skeleton.find_bone("Head")
    if head >= 0:
        var head_pose := skeleton.global_transform * skeleton.get_bone_global_pose(head)
        var face_forward := (skeleton.global_basis * skeleton.get_bone_global_pose(head).basis * skeleton.get_bone_global_rest(head).basis.inverse() * (skeleton.global_basis.inverse() * forward)).normalized()
        var centre := head_pose.origin + head_pose.basis.y.normalized() * 0.1
        var top := skeleton.find_bone("HeadTop_End")
        if top >= 0:
            centre = head_pose.origin.lerp((skeleton.global_transform * skeleton.get_bone_global_pose(top)).origin, 0.45)
        if not alive:
            stamps.append([centre, face_forward, FACE, 0.27, 0.95])
            stamps.append([centre + side * 0.06, (side + face_forward * 0.3).normalized(), BITE[1], 0.13, 0.9])
    var spots := [
        ["Neck", forward * 0.06 + side * 0.03, (forward + side * 0.5).normalized(), BITE[0], 0.17, 1.0],
        ["Neck", forward * 0.07 + Vector3.DOWN * 0.1, forward, STREAK[0], 0.3, 0.9],
        ["Chest", forward * 0.08, forward, SPLAT[0], 0.55, 0.85],
        ["Chest", forward * 0.08 + Vector3.UP * 0.08, forward, STREAK[1], 0.55, 0.85],
        ["LeftUpperArm", side * 0.05, side, BITE[2], 0.22, 1.0],
        ["Spine", forward * 0.08, forward, BITE[1], 0.3, 1.0],
        ["Spine", forward * 0.08 + Vector3.DOWN * 0.1, forward, STREAK[0], 0.45, 0.9],
        ["RightLowerArm", Vector3.UP * 0.05, Vector3.UP, BITE[0], 0.18, 1.0],
        ["LeftLowerArm", side * 0.04, side, STREAK[1], 0.35, 0.85],
        ["LeftUpperLeg", Vector3.UP * 0.08, Vector3.UP, BITE[2], 0.22, 1.0],
        ["RightUpperLeg", Vector3.UP * 0.08, Vector3.UP, BITE[0], 0.2, 0.95],
        ["LeftUpperLeg", Vector3.UP * 0.05 + forward * 0.1, Vector3.UP, SPLAT[1], 0.5, 0.8],
        ["RightHand", Vector3.UP * 0.03, Vector3.UP, SPLAT[1], 0.16, 0.9],
    ]
    for spot: Array in spots:
        var bone := skeleton.find_bone(spot[0])
        if bone >= 0:
            var at := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin + (spot[1] as Vector3)
            stamps.append([at, spot[2], spot[3], spot[4], spot[5]])
    _paint_body(model, stamps)
    GEAR.recolor(model, alive)
    var children_before := zombie.get_child_count()
    GEAR.attach(zombie, skeleton, forward, side)
    # El equipo cuelga del nodo en posición de mundo: se marca para quitarlo si el moribundo se levanta (turn()).
    for index in range(children_before, zombie.get_child_count()):
        zombie.get_child(index).set_meta("sit_gear", true)
    var parent := zombie.get_parent()
    # Charco bajo y delante del cuerpo.
    _flat_stain(parent, zombie.global_position + forward * 0.4 + side * 0.1 + Vector3(0, 0.012, 0), Vector3.UP, 1.5, SPLAT[1], 0.95)
    # Manchón en la pared tras la espalda: rastro de arrastre con chorreras.
    var wall_hit := _wall_point(zombie, -forward)
    var wall_pos := zombie.global_position - forward * 0.36 + Vector3(0, 0.55, 0)
    if not wall_hit.is_empty():
        wall_pos = Vector3(wall_hit[0].x, zombie.global_position.y + 0.55, wall_hit[0].z)
    _flat_stain(parent, wall_pos + forward * 0.006, forward, 1.3, STREAK[0], 0.9)
    _flat_stain(parent, wall_pos + forward * 0.007 + Vector3(0, -0.12, 0), forward, 0.9, SPLAT[0], 0.8)


## Pone el material de proyección sobre la malla del cuerpo. `stamps`: [centro mundo, normal mundo, celda, tamaño, fuerza].
static func _paint_body(model: Node3D, stamps: Array) -> void:
    for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if mi.skin == null:
            continue
        var to_mesh := mi.global_transform.affine_inverse()
        var scale := to_mesh.basis.get_scale().x
        var centers := PackedVector4Array()
        var normals := PackedVector4Array()
        var downs := PackedVector4Array()
        for st: Array in stamps:
            if centers.size() >= 16:
                break
            var c: Vector3 = to_mesh * (st[0] as Vector3)
            var n: Vector3 = (to_mesh.basis * (st[1] as Vector3)).normalized()
            var d: Vector3 = (to_mesh.basis * Vector3.DOWN).normalized()
            centers.append(Vector4(c.x, c.y, c.z, float(st[3]) * scale))
            normals.append(Vector4(n.x, n.y, n.z, float(st[2])))
            downs.append(Vector4(d.x, d.y, d.z, float(st[4])))
        while centers.size() < 16:
            centers.append(Vector4())
            normals.append(Vector4(0, 1, 0, 0))
            downs.append(Vector4(0, -1, 0, 0))
        var material := ShaderMaterial.new()
        material.shader = BLOOD_SHADER
        material.set_shader_parameter("atlas", ATLAS)
        material.set_shader_parameter("count", mini(stamps.size(), 16))
        material.set_shader_parameter("d_center", centers)
        material.set_shader_parameter("d_normal", normals)
        material.set_shader_parameter("d_down", downs)
        mi.material_overlay = material


## Plano de sangre pegado al suelo (normal arriba) o a una pared, con una celda del atlas. La parte baja de la imagen
## apunta al suelo, para que las chorreras caigan.
static func _flat_stain(parent: Node, at: Vector3, normal: Vector3, size: float, cell: int, strength: float) -> void:
    var quad := QuadMesh.new()
    quad.size = Vector2(size, size)
    var material := StandardMaterial3D.new()
    material.albedo_texture = ATLAS
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(1, 1, 1, strength)
    material.roughness = 0.2
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    material.uv1_scale = Vector3(0.25, 0.5, 1.0)
    material.uv1_offset = Vector3((cell % 4) * 0.25 + 0.001, (cell / 4) * 0.5 + 0.001, 0.0)
    quad.material = material
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.mesh = quad
    mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(mesh_instance)
    var z := normal.normalized()
    var y := Vector3.UP if absf(z.y) < 0.9 else Vector3.BACK
    var x := y.cross(z).normalized()
    y = z.cross(x).normalized()
    mesh_instance.global_transform = Transform3D(Basis(x, y, z), at)
    if absf(normal.y) > 0.9:
        mesh_instance.rotate_object_local(Vector3.BACK, randf() * TAU)


## Punto donde un rayo desde el pecho del cadáver choca con la pared (vacío si no hay).
static func _wall_point(zombie: Node3D, direction: Vector3) -> Array:
    var from := zombie.global_position + Vector3(0, 0.6, 0)
    var query := PhysicsRayQueryParameters3D.create(from, from + direction * 1.2, 1)
    var hit := zombie.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return []
    return [hit["position"]]
