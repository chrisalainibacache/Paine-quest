extends SkeletonModifier3D
## Dedos cerrados alrededor de lo que el infectado lleva en la mano (herramienta o algo por lanzar), encima de cualquier movimiento.
## Suelto como modificador cierra la derecha mientras `held` se vea; infected_tool.gd usa close() para las dos manos.

const FINGERS: PackedStringArray = ["Index", "Middle", "Ring", "Little"]
const PARTS: PackedStringArray = ["Proximal", "Intermediate", "Distal"]
const CURL: Array[float] = [70.0, 74.0, 42.0]   # grados: nudillo, media, punta
## Centro del puño en el espacio de la mano (y dedos, z palma), en fracciones del largo hasta el nudillo.
const PALM := Vector3(0.0, 0.86, 0.30)

var held: Node3D
var curl := 1.0


func _process_modification_with_delta(_delta: float) -> void:
    if held != null and is_instance_valid(held) and held.visible:
        close(get_skeleton(), "Right", curl, 1.0)


## Dónde queda el centro del puño derecho, en el espacio de la mano. Sin dedos en el esqueleto, el centro de la palma a ojo.
static func palm(skeleton: Skeleton3D) -> Vector3:
    var knuckle := skeleton.find_bone("RightMiddleProximal")
    return PALM * skeleton.get_bone_rest(knuckle).origin.y if knuckle >= 0 else Vector3(0.0, 0.07, 0.0)


static func close(skeleton: Skeleton3D, side: String, amount: float, weight: float) -> void:
    for finger in FINGERS:
        for k in 3:
            var bone := skeleton.find_bone(side + finger + PARTS[k])
            if bone >= 0:
                var pose := Quaternion(Vector3.RIGHT, deg_to_rad(CURL[k] * amount))
                skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(pose, weight))
    var sign := 1.0 if side == "Right" else -1.0
    var thumb: Array[Vector3] = [Vector3(20.0, 60.0 * sign, 0.0), Vector3(20.0, 0.0, 30.0 * sign), Vector3(20.0, 0.0, 35.0 * sign)]
    for j in 3:
        var bone := skeleton.find_bone(side + ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal"][j])
        if bone >= 0:
            var turn := thumb[j] * (PI / 180.0)
            var pose := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * Quaternion(turn.normalized(), turn.length())
            skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(pose, weight))
