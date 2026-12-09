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
    _aim(skeleton, to_model, "Neck", "Head", Vector3(0.30, 0.78, 0.55))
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


const STAIN_SCENE := preload("res://levels/kit/props/stain.tscn")
const GORE := preload("res://actors/enemies/infected_gore.gd")


## Remata el cadáver sentado: más sangre en la ropa, mordidas y desgarros donde corresponde, charco bajo el cuerpo y un
## manchón que baja por la pared tras él. Va diferido: el esqueleto ya está en el árbol y posado.
static func dress_sitting(zombie: Node3D, skeleton: Skeleton3D) -> void:
    if not is_instance_valid(zombie) or not zombie.is_inside_tree():
        return
    GORE.dress(zombie, 0.9)
    var model := zombie.get("model") as Node3D
    var forward := (model.global_basis * Vector3.FORWARD * -1.0)
    forward.y = 0.0
    forward = forward.normalized()
    var side := forward.cross(Vector3.UP).normalized()
    # Mordidas y heridas (cuello, hombro, antebrazo, muslo, vientre): decales pegados a los huesos.
    var spots := [["Neck", 0.0, 0.95], ["LeftUpperArm", 0.0, 0.9], ["RightLowerArm", 0.0, 0.9],
        ["LeftUpperLeg", 0.0, 0.95], ["Spine", 0.0, 0.95], ["RightUpperLeg", 0.0, 0.9]]
    for spot: Array in spots:
        var bone := skeleton.find_bone(spot[0])
        if bone < 0:
            continue
        var at := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin
        GORE.wound(zombie, at, at + (forward * 0.6 + Vector3.UP * 0.5).normalized())
    var parent := zombie.get_parent()
    # Charco bajo y delante del cuerpo.
    var pool := STAIN_SCENE.instantiate() as Node3D
    parent.add_child(pool)
    pool.global_position = zombie.global_position + Vector3(0, 0.014, 0) + forward * 0.25 + side * 0.1
    pool.scale = Vector3(2.0, 1, 2.0)
    pool.rotation.y = randf() * TAU
    # Manchón vertical en la pared, justo detrás de la espalda (la mancha plana se gira para mirar hacia adelante).
    var smear := STAIN_SCENE.instantiate() as Node3D
    parent.add_child(smear)
    smear.global_position = zombie.global_position - forward * 0.33 + Vector3(0, 0.55, 0)
    smear.global_basis = Basis(side, forward, side.cross(forward))
    smear.scale = Vector3(1.0, 1, 1.9)
