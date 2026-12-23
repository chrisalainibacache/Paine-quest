extends SkeletonModifier3D
## La cara mira un punto del mundo desde cualquier postura (agachada, inclinada), por encima de la animación. GestureRig también mira, pero
## parte de una persona de pie y con la cabeza derecha: agachada solo hundía más la cara. Corre aunque el diálogo pause el juego.

const NECK_SHARE := 0.5   # parte del giro que hace el cuello; la cabeza hace el resto
const MAX_ANGLE := deg_to_rad(75.0)
const TIME := 0.6

var _model: Node3D
var _point := Vector3.ZERO
var _goal := 0.0
var _weight := 0.0
var _clock := 0


static func of(skeleton: Skeleton3D, model: Node3D) -> Node:
    var look := skeleton.get_node_or_null("FaceLook")
    if look == null:
        look = load("res://actors/shared/face_look.gd").new()
        look.name = "FaceLook"
        look._model = model
        skeleton.add_child(look)
    return look


func look_at_point(point: Vector3) -> void:
    _point = point
    _goal = 1.0
    active = true
    get_skeleton().process_mode = Node.PROCESS_MODE_ALWAYS   # sin esto la pausa del diálogo deja la cara como la trae el clip


func release() -> void:
    _goal = 0.0
    get_skeleton().process_mode = Node.PROCESS_MODE_INHERIT


func _process_modification_with_delta(_delta: float) -> void:
    var now := Time.get_ticks_msec()
    var step := minf((now - _clock) / 1000.0, 0.05)
    _clock = now
    _weight = move_toward(_weight, _goal, step / TIME)
    if _weight <= 0.0:
        active = _goal > 0.0
        return
    var share := smoothstep(0.0, 1.0, _weight)
    var skeleton := get_skeleton()
    var neck := skeleton.find_bone("Neck")
    var head := skeleton.find_bone("Head")
    if neck >= 0 and head >= 0:
        _turn(skeleton, neck, head, NECK_SHARE * share)
        _turn(skeleton, head, head, share)


## Gira `bone` para acercar la cara al punto; `share` = qué parte del ángulo que falta.
func _turn(skeleton: Skeleton3D, bone: int, head: int, share: float) -> void:
    var pose := skeleton.get_bone_global_pose(head)
    var ahead := (skeleton.global_basis.inverse() * _model.global_basis * Vector3.BACK).normalized()
    var face := (pose.basis * skeleton.get_bone_global_rest(head).basis.inverse() * ahead).normalized()
    var goal := (skeleton.global_transform.affine_inverse() * _point - pose.origin).normalized()
    var axis := face.cross(goal)
    var angle := minf(face.angle_to(goal), MAX_ANGLE) * share
    if axis.length() < 0.001 or angle < 0.001:
        return
    var parent := skeleton.get_bone_parent(bone)
    var frame := skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
    skeleton.set_bone_pose_rotation(bone, Quaternion((frame.inverse() * axis.normalized()).normalized(), angle) * skeleton.get_bone_pose_rotation(bone))
